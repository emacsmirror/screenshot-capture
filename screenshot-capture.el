;;; screenshot-capture.el --- Grid-Select fun functions  -*- lexical-binding:t -*-

;; Author: Erica Lina Qi (Zenie) <EricaLinaQi@posteo.com>
;; Copyright (C) 2025 Erica Lina Qi <EricaLinaQi@posteo.com>
;;
;; Package-Requires: ((emacs "29.1") (perspective "2.20") (popper "0.4.8") (f "0.21.0"))
;; Keywords: convenience
;; URL: https://codeberg.org/ZeniesQis/screenshot-capture.git.el
;; Version: 0.1
;; SPDX-License-Identifier: GPL-2.0-or-later
;; Separator: -

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.


;;; Commentary:
;; This is a set of functions to capture the screen in video, and to take
;; screenshots from Emacs. The functions are interactive and can be called
;; directly and there is also a nice grid select which gives access to
;; all the functionality needed.
;;
;; There are a number variables to be set, but hopefully they are self
;; explanatory. I did not go crazy with options. There are so many it
;; would be a never ending process.
;;
;; Set the paths where you would like the videos and the screenshots to
;; go. They can go to different places. Set your screen size for ffmpeg.
;; Set the default-screenshot-fn, a there are two choices. They are
;; `screenshot-capture-scrot-scrot' and
;; `screenshot-capture-image-magick-scrot.' There are the extension
;; types for video and images. Which are mp4 and png by default. The
;; default screenshot type is :fullscreen. Image magick and scrot differ
;; a little in behavior, both offer selections but in different ways.
;; There are three screenshot types supported. :fullscreen,
;; :current-window, and :select-window
;;
;; The function `screenshot-capture-grid' is by far the easiest way to
;; take a screen shot or capture.
;;
;;
;; These functions require external command line utilities be installed
;; on your system.
;;
;; - ffmpeg   - screen video capture.
;; - image-magick - screenshots
;; - scrot    - screenshots
;; - wmctrl   - to get active window list.
;;
;; Screenshots can be taken with image-magick or scrot.
;;
;; Functions:

;; - screenshot-capture  - grid select of everything.
;;
;;   Video:
;; - screenshot-capture-ffmpeg - Use ffmpeg to record the screen
;; - screenshot-capture-stop  - send stop to the ffmpeg process
;; - screenshot-capture-kill  - killall ffmpeg processes.
;; - screenshot-capture-trim-video-end  -- trim the end of a video.
;;
;;   Screenshot
;; - screenshot-capture-image-magick-scrot - screenshot with image-magick
;; - screenshot-capture-scrot-scrot - screenshot with scrot.
;; - screenshot-capture-lazy-scrot - Screenshot, not too many questions.
;; - screenshot-capture-lazy-fs    - A lazy fullscreen screenshot.
;; - screenshot-capture-lazy-select-window  - A lazy select window version.
;;
;;   For convenience.
;; - screenshot-capture-dired-scrots  - Dired on screenshots directory.
;; - screenshot-capture-dired-capts   - Dired on captures directory.
;; - screenshot-capture-set-capture-delay   - set the capture delay to start.
;; - screenshot-capture-set-screenshot-delay - set the screenshot delay to start.
;;
;; Getting Started:

;; All functions can be called directly but there is also a nice
;; grid-select interface to access everything. You will need to require
;; =screenshot-capture= and set a few variables to your needs.

;; start with a require.
;; (require 'screenshot-capture)

;; Variables to set:

;; There are quite a lot of these for such a little package. The
;; defaults should work just fine for the most part, but there are a few
;; that are specific to your situation.

;; Save directories and screensize:

;; The most important are likely to be these first four. Where do you
;; want to put your screenshots and videos and how big is your screen?
;; This is necessary for ffmpeg to know what to capture. You may need to
;; adjust the frame-rate as well. YMMV.
;;
;; (setq screenshot-capture-ffmpeg-capture-dir "~/Documents/Pictures")
;;
;; (setq screenshot-capture-video-screen-size "1920x1080")
;;
;; (setq screenshot-capture-video-frame-rate "25")
;;
;; (setq screenshot-capture-screenshot-dir "~/Documents/Pictures")
;;
;; Delay to start:
;;
;; Set the default delay to wait before taking a screenshot or starting
;; a screen capture. These are also settable through the
;; `screen-capture' grid-select, or directly with functions.
;;
;; (setq screenshot-capture-screenshot-delay 10)
;;
;; (setq screenshot-capture-screen-capture-delay 0)
;;
;; Screenshot tool and default shot type:
;;
;; Do you want to use Scrot or Image Magick by default?
;; Assign either `screenshot-capture-image-magick-scrot' or
;; `screenshot-capture-scrot-scrot' depending on which you would like.
;;
;; Which type of screenshot do you want to be the default? Choices are
;; :full-screen, :select-window, and :current-window which works best
;; with Scrot. Both :full-screen and :select-window are available
;; directly from the `screen-capture' function's grid-select.
;;
;; This is really only important if you plan on calling
;; `screen-capture-lazy-scrot' directly. There are also
;; `screen-capture-lazy-fs' and `screen-capture-lazy-select' which take
;; care of two out of the three choices for screenshot type.
;;
;; (setq screenshot-capture-default-screenshot-fn
;;       'screenshot-capture-image-magick-scrot)
;;
;; (setq screenshot-capture-default-screenshot-type :fullscreen)
;;
;; Destination file types:
;;
;; What type of images and videos do you want?  These defaults work well.
;;
;; (setq screenshot-capture-default-image-extension ".png")
;;
;; (setq screenshot-capture-default-video-extension ".mp4")
;;
;; That is all there is. The easiest way to use all of this is to
;; use the function `screen-capture'. It does most everything here
;; and is super easy to use.

;;; Code:

(require 'grid-select)
(require 'f)


(defvar screenshot-capture-ffmpeg-capture-buffer
  "*screenshot-capture-ffmpeg-capture*"
  "The buffer name to run ffmpeg in when capturing the screen.")

(defvar screenshot-capture-screenshot-buffer
  "*screenshot-capture-screenshot*"
  "The buffer name to run the screenshot command.")

(defvar screenshot-capture-active-window-buffer
  "*screenshot-capture-active-windows*"
  "The buffer to use when running wmctrl to get active windows.")

(defvar screenshot-capture-ffmpeg-buffer
  "*screenshot-capture-ffmpeg*"
  "The buffer to use when running ffmpeg.")

(defvar screenshot-capture-ffmpeg-capture-process nil
  "The process of the ffmpeg capture.
This is so we can send it a Stop and delete it.")

(defvar screenshot-capture-screenshot-types
  '(:fullscreen :current-window :select-window)
  "The types of screenshots currently available.")

(defvar screenshot-capture-ffmpeg-capture-dir "~/Documents/Pictures"
  "Default directory to put video captures.")

(defvar screenshot-capture-video-screen-size "1920x1080"
  "The size of your video screen for ffmpeg.")

(defvar screenshot-capture-video-frame-rate "25"
  "Set the framerate for video capture.")

(defvar screenshot-capture-screenshot-dir "~/Documents/Pictures"
  "The default directory for screenshots.")

(defvar screenshot-capture-screenshot-delay 10
  "The default delay time before taking a screenshot.")

(defvar screenshot-capture-screen-capture-delay 0
  "The delay to wait before starting ffmpeg for a screen capture.")

(defvar screenshot-capture-default-screenshot-fn
  'screenshot-capture-image-magick-scrot
  "The default screen shot function for `screenshot-capture-lazy-scrot'.
Choose `screenshot-capture-image-magick-scrot' or
`screenshot-capture-scrot-scrot'")

(defvar screenshot-capture-default-image-extension ".png"
  "The defult image extension to use for screen shots.")

(defvar screenshot-capture-default-video-extension ".mp4"
  "The defult file extension to use for screen capture.")

(defvar screenshot-capture-default-screenshot-type :fullscreen
  "The default screenshot type.")

;;----------------------------------------------------------------------
;; Display buffer Alist. We don't want async windows ruining our shots.
;;----------------------------------------------------------------------

(add-to-list 'display-buffer-alist
             (cons (rx-to-string screenshot-capture-screenshot-buffer)
                   (cons 'display-buffer-no-window
                         '((allow-no-window . t)))))

(add-to-list 'display-buffer-alist
             (cons (rx-to-string  screenshot-capture-ffmpeg-capture-buffer)
                   (cons 'display-buffer-no-window
                         '((allow-no-window . t)))))

(defun screenshot-capture-check-scrot-ffmpeg-execs ()
  "Check to ensure that executables are available.
These functions need ffmpeg, image-magick, scrot and wmctrl."
  (interactive)
  (if (not (and (executable-find "ffmpeg")
                (executable-find "import")
                (executable-find "scrot")
                (executable-find "wmctrl")))
      (message
       "screenshot-capture: Screenshots and screen capture need the following
executables: ffmpeg, image-magick/import, scrot, and wmctrl.")))

;;----------------------------------------------------------------------
;; The grid select and some convience functions for the actions.
;;----------------------------------------------------------------------

(defun screenshot-capture ()
  "A grid select for screen capture and screenshots.
Uses ffmpeg, image-magick/import or scrot."
  (interactive)

  (let ((action-list
         (list
          '("Stop!" . screenshot-capture-ffmpeg-capture-stop)
          ;;'("Kill!" . screenshot-capture-ffmpeg-capture-kill)
          '("Scrot FS!" . screenshot-capture-lazy-fs)
          '("Capture!" . screenshot-capture-ffmpeg-capture)
          '("Scrot Select!" . screenshot-capture-lazy-select-window)
          (cons (format "shot Delay %s" screenshot-capture-screenshot-delay) #'screenshot-capture-set-screenshot-delay)
          (cons (format "capt Delay %s" screenshot-capture-screen-capture-delay) #'screenshot-capture-set-capture-delay)
          '("Dired shots" . screenshot-capture-dired-scrots)
          '("Dired capts" . screenshot-capture-dired-capts)
          '("Trim End" . screenshot-capture-ffmpeg-trim-end))))
    
    (grid-select :action-list action-list
                 :grid-face 'grid-select-grid-faceL
                 :current-face 'grid-select-current-faceL
                 :empty-face 'grid-select-empty-faceL)))

(defun screenshot-capture-dired-scrots ()
  "Dired on the default screenshot directory."
  (interactive)
  (dired screenshot-capture-screenshot-dir))

(defun screenshot-capture-dired-capts ()
  "Dired on the default screenshot directory."
  (interactive)
  (dired screenshot-capture-ffmpeg-capture-dir))

(defun screenshot-capture-lazy-fs ()
  "An even lazier fullscreen shot."
  (interactive)
  (screenshot-capture-lazy-scrot :screenshot-type :fullscreen))

(defun screenshot-capture-lazy-select-window ()
  "An even lazier `selected-window' shot."
  (interactive)
  (screenshot-capture-lazy-scrot :screenshot-type :select-window))

(defun screenshot-capture-set-capture-delay ()
  "A simple prompt to set the ffmpeg capture delay."
  (interactive)
  (setq screenshot-capture-screen-capture-delay
        (read-number "ffmpeg capture delay: "
                     screenshot-capture-screen-capture-delay)))

(defun screenshot-capture-set-screenshot-delay ()
  "A simple prompt to set the screenshot delay."
  (interactive)
  (setq screenshot-capture-screenshot-delay
        (read-number "Screenshot delay: "
                     screenshot-capture-screenshot-delay)))

;;-----------------------------------------------------------
;; FFmpeg to capture video.
;;-----------------------------------------------------------

(defun screenshot-capture-ffmpeg (&optional filename delay)
  "Capture fullscreen video using ffmpeg.

FILENAME is the file to save to.
DELAY is how many seconds to wait before starting the capture.

Be sure to set your screen size in
`screenshot-capture-video-screen-size' You may also need to adjust your
frame rate. in `screenshot-capture-video-frame-rate'."
  (interactive
   (list
    (read-file-name "File for screen capture: "
                    screenshot-capture-ffmpeg-capture-dir)
    (read-number "Delay start in seconds: "
                 screenshot-capture-screen-capture-delay)))
  
  (let* ((file-path (screenshot-capture-get-simple-filename
                     filename
                     screenshot-capture-default-video-extension))
         (file? (screenshot-capture-check-destination-file file-path))
         (command (screenshot-capture-format-ffmpeg-command
                   file-path delay)))

    (if (executable-find "ffmpeg")
        (when (not file?)
          (progn
            (message
             "screenshot-capture: Starting ffmpeg screen capture: %s" command)
            (setq screenshot-capture-ffmpeg-capture-process
                  (start-process-shell-command
                   "ffmpeg-capture"
                   screenshot-capture-ffmpeg-capture-buffer
                   command))))
      (message
       "screenshot-capture: The executable: ffmpeg is needed for this function."))))

(defun screenshot-capture-format-ffmpeg-command (file-path &optional delay)
  "Create the ffmpeg command for a screen capture.
FILE-PATH is the file to save to.
DELAY is how many seconds to wait before starting the capture.

This is an example of the command used.
ffmpeg -video_size 1920x1080 -framerate 25 -f x11grab -i :0.0+0,0 output.mp4"

  (let* ((command-fmt
          "ffmpeg -video_size %s -framerate %s -f x11grab -i :0.0+0,0 %s")
         (command (format command-fmt screenshot-capture-video-screen-size
                          screenshot-capture-video-frame-rate file-path))
         (delay (or delay screenshot-capture-screen-capture-delay)))
    
    (if (> 0 delay)
        (format "sleep %s; %s" delay command)
      command)))

(defun screenshot-capture-get-simple-filename (filename extension)
  "Insure there is a FILENAME with a good EXTENSION and path."
  (let* ((fname (or filename
                    (read-no-blanks-input
                     "Image/video simple file name: ")))
         (file-has-ext (file-name-extension fname))
         (file-has-dir (file-name-directory fname))
         (fname (if file-has-ext fname (concat fname extension))))
    
    (if file-has-dir
        fname
      (file-name-concat screenshot-capture-screenshot-dir fname))))

(defun screenshot-capture-check-destination-file (filename)
  "Check to see if the FILENAME exists and ask to delete it.
Returns if the file still exists. t or nil."
  (when (f-file? filename)
    (if (yes-or-no-p (format "%s file exists, delete it? " filename))
        (delete-file filename)
      (message "Move the file or choose another and try again.")))
  (f-file? filename))

(defun screenshot-capture-kill ()
  "The brute force method, Tell ffmpeg to quit.
This until `start-process' works."
  (interactive)
  (shell-command "killall ffmpeg"))

(defun screenshot-capture-stop ()
  "Tell ffmpeg to quit.
When `start-process' starts working."
  (interactive)
  (when screenshot-capture-ffmpeg-capture-process
    (message "screenshot-capture: Stopping ffmpeg screen capture: %s"
             screenshot-capture-ffmpeg-capture-process)
    
    (signal-process screenshot-capture-ffmpeg-capture-process 'STOP)
    (delete-process screenshot-capture-ffmpeg-capture-process)
    (setq screenshot-capture-ffmpeg-capture-process nil)))

(defun screenshot-capture-trim-video-end (input-file output-file seconds)
  "Trim the end of the INPUT-FILE by SECONDS into the OUTPUT-FILE."
  (interactive
   (list
    (read-file-name "Input video: ")
    (read-file-name "Output video: ")
    (read-number "Number of seconds to trim: " 10)))
  
  (if (executable-find "ffmpeg")
      (let* ((input-file (or input-file
                             (read-file-name "Input video: ")))
             (output-file (or output-file
                              (read-file-name "Output video: ")))
             (seconds (or seconds
                          (read-number "Number of seconds to trim: "
                                       10)))
             (command (format "ffmpeg -sseof -%s -i %s -c copy %s"
                              seconds input-file output-file) ))
        (message "screenshot-capture: Trimming the end of a video: %s" command)
        (async-shell-command command))
    (message
     "screenshot-capture: The executable: ffmpeg is needed for this function.")))

;;---------------------------------------------------------------------
;; Image-magick for screenshots
;;---------------------------------------------------------------------

(defun screenshot-capture-image-magick-scrot (filename &optional screenshot-type delay)
  "Take a screenshot with image-magick.
FILENAME is the file to save to.
SCREENSHOT-TYPE is fullscreen, current-window or `select-window'.
Note that :current-window is not directly supported. Image-magick
can take window ID's or titles, but that is an extra step.

DELAY is how many seconds to wait before taking the screenshot.
For image-magick that is a sleep command just before the
call to import. The command is an sync-shell-command so
that means it will be sleeping there instead of in Emacs.

Everything except FILENAME has defaults it can fall back to.

Example CLI commands:
To get a selection...
import image.png

To get the whole screen.
import -window root image.png.

Capture an open window with its ID or title.
$ import -window \"Calculator\" image.png."

  (interactive
   (list
    (read-file-name "File for screen shot: " screenshot-capture-screenshot-dir)
    (completing-read "full-screen or window: " screenshot-capture-screenshot-types)
    (read-number "Delay shot in seconds: " screenshot-capture-screenshot-delay)))

  (if (executable-find "import")
      (let* ((command (screenshot-capture-format-image-magick-cmd
                       screenshot-type filename delay)))
        (message "screenshot-capture: Taking image-magick screenshot: %s" command)
        (async-shell-command command screenshot-capture-screenshot-buffer))))

(defun screenshot-capture-format-image-magick-cmd (screenshot-type filename delay)
  "Format the commandline for an image-magick screenshot.
Using the SCREENSHOT-TYPE, FILENAME, and DELAY."
  (let* ((screenshot-type (or screenshot-type screenshot-capture-default-screenshot-type))
         (delay (or delay screenshot-capture-screenshot-delay))
         ;; magick only knows window ids and titles.
         ;; select-window is the default.
         (window-title (when (equal screenshot-type :current-window)
                         (screenshot-capture-select-window-title)))
         
         (first-arg (cond
                     ((equal screenshot-type :fullscreen)
                      "-window root")
                     
                     ((equal screenshot-type :current-window)
                      (format "-window \"%s\"" window-title))
                     
                     (t "")))
         
         (command-fmt "import %s %s")
         (command-fmt (if (< 0 delay)
                          (format "sleep %s; %s" delay command-fmt)
                        command-fmt)))
    
    (format command-fmt first-arg filename)))

;;---------------------------------------------------------------------
;; Scrot for screenshots
;;---------------------------------------------------------------------

(defun screenshot-capture-scrot-scrot (filename &optional screenshot-type delay)
  "Take a screenshot with scrot.
FILENAME is the file to save to.
SCREENSHOT-TYPE is fullscreen, current-window or `select-window'.
DELAY is how many seconds to wait before taking the screenshot.

Everything except FILENAME has defaults it can fall back to.

Example CLI commands:
scrot -u   -- current window.
scrot -s   -- selection.
scrot -d 10  -- delay 10 seconds.
scrot image.jpg -- save to file."
  
  (interactive
   (list
    (read-file-name "File for screen shot:" screenshot-capture-screenshot-dir)
    (completing-read "full-screen or window" screenshot-capture-screenshot-types)
    (read-number "Delay for screenshot" screenshot-capture-screenshot-delay)))
  
  (if (executable-find "scrot")
      (let* ((command (screenshot-capture-format-scrot-cmd screenshot-type filename delay)))
        
        (message "screenshot-capture: Taking scrot screenshot: %s" command)
        (async-shell-command command screenshot-capture-screenshot-buffer))
    
    (message "screenshot-capture: The executable: scrot is needed for this function.")))

(defun screenshot-capture-format-scrot-cmd (screenshot-type filename delay)
  "Format the commandline for an image-magick screenshot.
Using the SCREENSHOT-TYPE, FILENAME, and DELAY."
  (let* ((screenshot-type (or screenshot-type screenshot-capture-default-screenshot-type))
         (delay (or delay screenshot-capture-screenshot-delay))
         
         (args (cond
                ((equal screenshot-type :full-screen) "")
                ((equal screenshot-type :current-window) "-u")
                ((equal screenshot-type :select-window) "-s")
                (t "")))
         
         (args (if (< 0 delay)
                   (format "%s -d %s" args delay)
                 args))
         
         (command-fmt "scrot %s %s"))
    
    (format command-fmt args filename)))

(cl-defun screenshot-capture-lazy-scrot (&key file func screenshot-type)
  "Take a screenshot without too many questions.

FILE can have an extension or not. If not it will take the one in
`screenshot-capture-default-image-extension'. The name will be prompted for if not
given,interactively or programatically.

FUNC is the function to use for screen shots.The function should take a
filename and type where type is one of the values in
`screenshot-capture-screenshot-types'. The screenshot-capture functions
that do that are `screenshot-capture-scrot-scrot'and
`screenshot-capture-image-magick-scrot.' Either can be set as the
default in `screenshot-capture-default-screenshot-fn'.

SCREENSHOT-TYPE is one of the values from `screenshot-capture-screenshot-types'.
Note that screenshot-capture-magick-scrot does not support :current-window."
  (interactive
   (list
    (read-no-blanks-input "Image file name" "foo")))
  
  (let* (
         (file-path (screenshot-capture-get-simple-filename file screenshot-capture-default-image-extension))
         (func (or func screenshot-capture-default-screenshot-fn))
         (type (or screenshot-type screenshot-capture-default-screenshot-type)))

    (funcall func file-path type)))

;;---------------------------------------------------------------------
;; Active windows list.  Uses the shell command wmctrl.
;;---------------------------------------------------------------------

(defun screenshot-capture-window-cons (window-line)
  "Split a line from wmctrl and create a cons.
The cons will have the window ID and title. Argument WINDOW-LINE The
line identifying a window with it's ID and title."
  (let* ((split-line (split-string window-line " "))
         (id (car split-line))
         (title (string-join
                 (delete ""
                         (cddr (cddr split-line)))
                 " ")))
    
    (when (and (< 0 (length id))
               (< 0 (length title)))
      (cons id title))))


(defun screenshot-capture-active-windows ()
  "Use wmctrl -lx to create a list of window id's with their titles."
  (if (executable-find "wmctrl")
      (progn
        (with-current-buffer (get-buffer-create screenshot-capture-active-window-buffer))
        (shell-command "wmctrl -lx" screenshot-capture-active-window-buffer)

        (with-current-buffer "wmctrl-windows"
          (delete nil
                  (mapcar 'screenshot-capture-window-cons
                          (split-string (buffer-string) "\n")))))
    (message "screenshot-capture: The executable: wmctrl is needed for this function.")))

(defun screenshot-capture-active-window-titles ()
  "Return a list of active window titles."
  (mapcar #'cdr (screenshot-capture-active-windows)))

(defun screenshot-capture-select-window-title ()
  "Select a window title from the list of active windows."
  (completing-read "Select Window: " (screenshot-capture-active-window-titles)))

(provide 'screenshot-capture)
;;; screenshot-capture.el ends here.
