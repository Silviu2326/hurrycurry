(use-modules (guix channels)
             (guix inferior)
             (guix profiles)
             (guix ui)
             (srfi srfi-11))

(define channels
  (list
   (channel
     (name 'guix)
     (url "https://git.guix.gnu.org/guix.git")
     (branch "master")
     (commit
      "733be4b68b4521e86bd66cc2e35e250383e78175")
     (introduction
      (make-channel-introduction
       "9edb3f66fd807b096b48283debdcddccfea34bad"
       (openpgp-fingerprint
        "BBB0 2DDF 2CEA F6A8 0D1D  E643 A2A0 6DF2 A33A 54FA"))))))

(define inferior
  (inferior-for-channels channels))

(define (pkg spec)
  (let-values (((name version output)
                (package-specification->name+version+output spec)))
    (list (car (lookup-inferior-packages inferior name version))
          output)))
(define (pkgs . args)
  (map pkg args))

(packages->manifest
 (pkgs "bash"
       "coreutils" "findutils" "sed" "grep"
       "make"
       "rust" "rust:cargo" "rust:tools" "gcc-toolchain"
       "rust-analyzer"
       "node" "esbuild"
       "godot" "ffmpeg" "graphviz"
       "nss-certs"))
