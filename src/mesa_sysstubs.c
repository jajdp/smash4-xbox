/* Stand-ins for desktop-only functions Mesa's Dozen driver imports (Win32 WSI over GDI,
 * the shader disk cache path and the DXIL.dll version query). Defining them here keeps
 * user32, gdi32, shell32 and version.dll out of vulkan_dzn.dll's import table. */

typedef unsigned long long u64;

#define UWP_STUB(name, value) \
	u64 name(void) { return (u64)(value); } \
	void* __imp_##name = (void*)&name;

/* GetClientRect can NOT be a stub that returns zero.
 *
 * Mesa's Windows WSI measures the window with this call and, if it fails, gives the surface up
 * for lost:
 *
 *     if (!GetClientRect(surface->hwnd, &win_rect))
 *        return VK_ERROR_SURFACE_LOST_KHR;          // wsi_common_win32.cpp
 *
 * On an Xbox there are no Win32 windows to measure: there is a CoreWindow, and the one that
 * knows it is the executable. So it is asked, through two functions it exports -- uwp_get_width
 * and uwp_get_height -- and the answer is yes. Without this it makes no difference what `hwnd`
 * holds: the first query of the surface's capabilities fails and there is no picture. */

typedef struct { long left, top, right, bottom; } uwp_rect;
typedef unsigned int (*uwp_size_fn)(void);

/* From kernel32, which the container does have. Declared by hand so as not to drag windows.h in. */
void* __stdcall GetModuleHandleW(const unsigned short* name);
void* __stdcall GetProcAddress(void* module, const char* name);

static uwp_size_fn uwp_width_fn;
static uwp_size_fn uwp_height_fn;
static int uwp_looked;

static void uwp_look_for_size(void)
{
	void* exe;
	if (uwp_looked)
		return;
	uwp_looked = 1;
	exe = GetModuleHandleW(0);
	if (exe == 0)
		return;
	uwp_width_fn = (uwp_size_fn)GetProcAddress(exe, "uwp_get_width");
	uwp_height_fn = (uwp_size_fn)GetProcAddress(exe, "uwp_get_height");
}

int __stdcall GetClientRect(void* hwnd, uwp_rect* rect)
{
	(void)hwnd;
	if (rect == 0)
		return 0;
	uwp_look_for_size();
	rect->left = 0;
	rect->top = 0;
	rect->right = uwp_width_fn ? (long)uwp_width_fn() : 1920;
	rect->bottom = uwp_height_fn ? (long)uwp_height_fn() : 1080;
	return 1;
}
void* __imp_GetClientRect = (void*)&GetClientRect;

UWP_STUB(GetDC, 0)
UWP_STUB(CreateCompatibleDC, 0)
UWP_STUB(CreateDIBSection, 0)
UWP_STUB(DeleteDC, 0)
UWP_STUB(DeleteObject, 0)
UWP_STUB(GetObjectA, 0)
UWP_STUB(SelectObject, 0)
UWP_STUB(StretchBlt, 0)
UWP_STUB(SHGetFolderPathA, 0x80004005) /* E_FAIL: no disk cache directory */
UWP_STUB(GetFileVersionInfoSizeW, 0)
UWP_STUB(GetFileVersionInfoW, 0)
UWP_STUB(VerQueryValueW, 0)
