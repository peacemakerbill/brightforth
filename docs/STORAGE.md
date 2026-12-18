# Where files are kept

Every Brightforth service that keeps files uses the same settings, so changing the place takes one edit in each service's `.env` file, or a few clicks in the console.

The services that keep files are auth (identity documents), social (pictures for posts, campaigns and profiles) and messenger (chat attachments, group photos, status media). The others hold no files. Campaign pictures are kept by social.

## On this machine

By default every service writes under `~/MyProjects/file-storage/BrightForth`, each in its own folder:

```
BrightForth/
  auth/        identity documents
  social/      pictures
  messenger/   chat attachments, group photos, status media
```

To use another folder, set `STORAGE_ROOT` in the `.env` file of each service to the shared folder. The service adds its own folder name.

## On a NAS or other network share

Mount the share on the machine first, for example with an entry in `/etc/fstab` for an SMB or NFS share at `/mnt/nas`. The services never mount anything themselves. Then set this in each service's `.env`:

```
STORAGE_MODE=NETWORK
STORAGE_NETWORK_MOUNT_PATH=/mnt/nas
STORAGE_NETWORK_DIRECTORY=BrightForth
```

With `STORAGE_NETWORK_REQUIRE_MOUNT=true`, which is the default, a service refuses to write when `/mnt/nas` is not really a network share. This stops a dropped share from quietly filling the local disk under the empty mount folder.

## From the console

Sign in to the console of auth, social or messenger as an administrator and open the **Storage** tab. It shows where files are going now, whether that works, and how much space is free. To change it, choose LOCAL or NETWORK, pick the folder, press **Test**, then **Save**. Test creates the folder and writes a small file, and for a share it checks the share is really mounted. Nothing is saved until Test passes.

A folder chosen in the console wins over `.env` until **Reset to .env** is pressed. Files saved in an earlier folder are still found after a change, so moving storage never loses a file. Moving the files themselves is a copy you do on the machine, for example `rsync -a old/social/ new/social/`.

Administrators can only choose folders inside `STORAGE_ALLOWED_ROOTS`, which by default is `STORAGE_ROOT` and the NAS mount path. To allow more, list them separated by commas.

## Backups

Files and their records are separate. Back up the storage folder and MongoDB together.
