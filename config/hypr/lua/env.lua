local function read_hostname()
	local hostname = os.getenv("HOSTNAME")
	if hostname and hostname ~= "" then
		return hostname
	end

	local file = io.open("/etc/hostname", "r")
	if not file then
		return ""
	end

	hostname = file:read("*l") or ""
	file:close()

	return hostname
end

local function set_env(vars)
	for key, value in pairs(vars) do
		hl.env(key, value)
	end
end

local hostname = read_hostname()

set_env({
	XCURSOR_THEME = "elementary",
	HYPRCURSOR_THEME = "hyprelementary",
	XCURSOR_SIZE = "12",
	HYPRCURSOR_SIZE = "24",

	CLUTTER_BACKEND = "wayland",
	GDK_BACKEND = "wayland,x11,*",

	QT_AUTO_SCREEN_SCALE_FACTOR = "1",
	QT_QPA_PLATFORM = "wayland;xcb",
	QT_QPA_PLATFORMTHEME = "qt6ct",
	QT_SCALE_FACTOR = "1",
	QT_WAYLAND_DISABLE_WINDOWDECORATION = "1",

	XDG_CURRENT_DESKTOP = "Hyprland",
	XDG_SESSION_DESKTOP = "Hyprland",
	XDG_SESSION_TYPE = "wayland",

	XDG_SCREENSHOTS_DIR = os.getenv("HOME") .. "/Pictures/Screenshots",
	DEFAULT_TARGET_DIR = os.getenv("HOME") .. "/Pictures/Screenshots",
	DATE_FORMAT = "%Y-%m-%d-%H%M%S",

	MOZ_ENABLE_WAYLAND = "1",
	ELECTRON_OZONE_PLATFORM_HINT = "auto",
	ELECTRON_ENABLE_FEATURES = "ElasticOverscroll,TouchpadOverscrollHistoryNavigation",
	WLR_RENDERER_ALLOW_SOFTWARE = "1",

	SDL_VIDEODRIVER = "wayland",
	EGL_PLATFORM = "wayland",
})

local function amd_igpu_primary()
	local profile = {
		LIBVA_DRIVER_NAME = "radeonsi",
	}
	if os.getenv("HYPR_GPU_MODE") == "nvidia" then
		profile.__NV_PRIME_RENDER_OFFLOAD = "1"
		profile.__GLX_VENDOR_LIBRARY_NAME = "nvidia"
		profile.__EGL_VENDOR_LIBRARY_FILENAMES =
			"/run/opengl-driver/share/glvnd/egl_vendor.d/10_nvidia.json:"
			.. "/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json"
		profile.LIBVA_DRIVER_NAME = "nvidia"
		profile.NVD_BACKEND = "direct"
		profile.MOZ_DISABLE_RDD_SANDBOX = "1"
		profile.__GL_SHADER_DISK_CACHE = "1"
		profile.__GL_SHADER_DISK_CACHE_SIZE = "512"
		profile.__GL_SHADER_DISK_CACHE_SKIP_CLEANUP = "1"
	else
		profile.__GLX_VENDOR_LIBRARY_NAME = "mesa"
		profile.__EGL_VENDOR_LIBRARY_FILENAMES =
			"/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json:"
			.. "/run/opengl-driver/share/glvnd/egl_vendor.d/10_nvidia.json"
		profile.VK_DRIVER_FILES =
			"/run/opengl-driver/share/vulkan/icd.d/radeon_icd.x86_64.json"
		profile.VK_ICD_FILENAMES = profile.VK_DRIVER_FILES
	end
	return profile
end

local function intel_igpu()
	return {
		LIBVA_DRIVER_NAME = "iHD",
	}
end

local gpu_profiles = {
	chaeri = amd_igpu_primary(),
	bitcrusher = amd_igpu_primary(),
	voidroid = intel_igpu(),
	default = {
		LIBVA_DRIVER_NAME = "nvidia",
		GBM_BACKEND = "nvidia-drm",
		__GLX_VENDOR_LIBRARY_NAME = "nvidia",
		__NV_PRIME_RENDER_OFFLOAD = "1",

		MOZ_DISABLE_RDD_SANDBOX = "1",
		NVD_BACKEND = "direct",
		__EGL_VENDOR_LIBRARY_FILENAMES = "/usr/share/glvnd/egl_vendor.d/10_nvidia.json",
		CUDA_DISABLE_PERF_BOOST = "1",

		__GL_SHADER_DISK_CACHE = "1",
		__GL_SHADER_DISK_CACHE_CLEANUP = "1",
		__GL_SHADER_DISK_CACHE_SIZE = "10",
		__GL_GSYNC_ALLOWED = "1",
		__GL_VRR_ALLOWED = "1",
	},
}

set_env(gpu_profiles[hostname] or gpu_profiles.default)
