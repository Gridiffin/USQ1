# UNIMAS SIDE QUEST — User Manual

## Overview

UNIMAS Side Quest is a mobile service-advertisement app (Flutter) for UNIMAS students to offer and find services such as delivery, tutoring, food, and small jobs. The app uses Firebase for authentication, data storage, and messaging. Images are uploaded to Cloudinary.

## Key Features

- Register and log in using Matric No. or email.
- Browse service listings (title, description, price, category).
- View service details, comments and ratings.
- In-app one-to-one chat between customer and service provider.
- Create, edit, and delete service listings (with image upload to Cloudinary).
- User profile settings and profile picture upload.
- Report users and submit feedback (reports stored to Firestore).

## Prerequisites (for end users)

- A supported device with the app installed (Android / iOS / web). If you do not have a published installable build, ask your administrator for an installation package or link.
- A UNIMAS account (Matric No. or email) registered in the app.
- Internet connection for sign-in, browsing listings, messaging, and image uploads.

## Starting the App (Non‑technical)

1. Open the installed UNIMAS Side Quest app on your device.
2. Wait on the splash screen until the app navigates to the Login screen.
3. If you have an account, enter your Matric No. or email and password then tap **Login**.
4. If you do not have an account, tap **Sign Up / Create An Account** and follow the Register steps.

## Main Use Cases & Step‑by‑Step Instructions

**1) Register an account**
1. Tap **Sign Up** on the Login screen.
2. Complete the registration form and submit.
3. (If email verification is required) Check your inbox for a verification email and follow the link.

**2) Log in**
1. On the Login screen, enter your Matric No. or email and password.
2. Tap **Login**.
3. If login fails, follow the troubleshooting tips below.

**3) Browse listings**
1. After login, the home view lists available services.
2. Tap a listing to open the Service Details page to view images, description, price, tags, ratings, and comments.

**4) Start a chat with a service provider**
1. On a Service Details page, tap **Chat**.
2. The app creates (or opens) a private chat and navigates to the chat screen.
3. Type in the message field and tap the send icon.

**5) Create or edit a service listing**
1. Go to your profile or the Create Listing screen (labelled **Create New Listing**).
2. Enter title, description, category, price type, price, and tags.
3. Tap to pick an image (gallery). The image is uploaded to Cloudinary.
4. Tap **Create Listing** (or **Update Listing**) to save.

**6) Rate and comment on a service**
1. On the Service Details page, choose a star rating (1–5) to rate.
2. Use the Comments box to add a comment and tap send.

**7) Update profile and profile picture**
1. Open **Settings** from your profile screen.
2. Tap **Change Profile Picture** to pick an image from your gallery. The image uploads to Cloudinary.
3. Edit your name and tap **Save**.

## Common Troubleshooting Tips

- Login fails:
  - Ensure Matric No. or email and password are correct.
  - Try entering the full email address (app also tries common UNIMAS domains).
  - If you forgot your password, use **Forgot Password** to reset it.

- Images fail to upload:
  - Check your internet connection.
  - The app uses Cloudinary; if upload fails, try again later or contact the app administrator (TODO: contact info).

- Messages not sending or chat missing messages:
  - Ensure you are online and that the other user has not deleted the chat.
  - Restart the app and try again.

- App crashes or freezes:
  - Try closing and re-opening the app.
  - Clear app cache (device settings) and re-login.
  - If the crash persists, record the steps and send logs to the maintainer (TODO: contact info).

## FAQ

- Q: What can I use instead of my Matric No. to log in?
  - The app accepts full UNIMAS email addresses and common UNIMAS email domains; if only your Matric No. is available, the app will attempt likely UNIMAS email domains automatically.

- Q: How do I report an abusive user?
  - In a chat, tap the flag icon (Report user), choose a report type, add details, and submit. Reports are sent to Firestore for admin review.

- Q: Can I edit or delete my listing?
  - Yes — open the listing you created and use the edit flow; save to update. Deletion is available from your listings (TODO: exact menu path depends on UI flow).

- Q: Where are images stored?
  - Images uploaded from the app are uploaded to Cloudinary; listing records store an `imageUrl` that points to the uploaded image.

## Contact & Support

- App maintainer / admin contact: TODO — not specified in repository.

---
*Note: This user manual is generated from the current project source files. Any missing deployment or contact details are marked TODO.*
