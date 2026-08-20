// Link against quill (github.com/MaximeRivest/quill) + the device's libqsgepaper.
// QUILL_DIR: dir containing libquill.so (and its build/ or vendor/ subdir).
//   Defaults to ../../quill relative to this crate (a side-by-side checkout).
// RM_SYSROOT_LIB (optional): SDK target lib dir, added as an rpath-link.
fn main() {
    let quill = std::env::var("QUILL_DIR")
        .unwrap_or_else(|_| concat!(env!("CARGO_MANIFEST_DIR"), "/../quill").to_string());
    println!("cargo:rustc-link-search=native={quill}");
    println!("cargo:rustc-link-search=native={quill}/build");
    println!("cargo:rustc-link-search=native={quill}/vendor");
    println!("cargo:rustc-link-lib=dylib=quill");
    println!("cargo:rustc-link-lib=dylib=qsgepaper");
    // On the device, libquill.so lives in /home/root/quill and libqsgepaper in
    // the vendor scenegraph plugin dir.
    println!("cargo:rustc-link-arg=-Wl,-rpath,/home/root/quill:/usr/lib/plugins/scenegraph");
    if let Ok(dir) = std::env::var("RM_SYSROOT_LIB") {
        println!("cargo:rustc-link-arg=-Wl,-rpath-link,{dir}");
    }
}
