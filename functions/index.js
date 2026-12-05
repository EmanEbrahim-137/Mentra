const {setGlobalOptions} = require("firebase-functions/v2");
const {
  onDocumentCreated,
  onDocumentUpdated,
} = require("firebase-functions/v2/firestore");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");

initializeApp();
setGlobalOptions({region: "europe-west1"});

const STAFF_ROLES = ["technician", "supervisor", "facility_manager"];

const STATUS_MESSAGES = {
  approved: {
    title: (code) => `Request ${code} approved`.replace("  ", " ").trim(),
    body: (title) => `"${title}" was approved and is awaiting assignment.`,
    type: "request_approved",
  },
  assigned: {
    title: (code) => `Request ${code} accepted`.replace("  ", " ").trim(),
    body: (title) => `"${title}" was accepted.`,
    type: "request_accepted",
  },
  rejected: {
    title: (code) => `Request ${code} rejected`.replace("  ", " ").trim(),
    body: (title) => `"${title}" was rejected.`,
    type: "request_rejected",
  },
  completed: {
    title: (code) => `Request ${code} completed`.replace("  ", " ").trim(),
    body: (title) => `"${title}" has been completed.`,
    type: "request_completed",
  },
  resolved: {
    title: (code) => `Request ${code} completed`.replace("  ", " ").trim(),
    body: (title) => `"${title}" has been completed.`,
    type: "request_completed",
  },
};

// Must match NotificationService.roleTopic()/userTopic() in the Flutter app.
const roleTopic = (role) => `role_${role.toLowerCase()}`;
const userTopic = (email) =>
  "user_" + email.trim().toLowerCase().replace(/[^a-z0-9\-_.~%]/g, "_");

async function notify({title, body, type, requestId, topics, pushOnly}) {
  if (topics.length === 0) return;

  // Status updates write the inbox document from the app so the
  // requester sees it even before this function is redeployed.
  if (!pushOnly) {
    await getFirestore().collection("notifications").add({
      title,
      body,
      type,
      requestId,
      audiences: topics,
      readBy: [],
      createdAt: FieldValue.serverTimestamp(),
    });
  }

  const condition = topics.map((t) => `'${t}' in topics`).join(" || ");
  await getMessaging().send({
    condition,
    notification: {title, body},
    data: {type, requestId},
    android: {
      priority: "high",
      notification: {channelId: "mentara_requests"},
    },
  });
}

exports.onRequestCreated = onDocumentCreated("requests/{id}", async (event) => {
  const r = event.data && event.data.data();
  if (!r) return;

  await notify({
    title: `New request ${r.code || ""}`.trim(),
    body: `${r.title} · ${r.location}`,
    type: "request_created",
    requestId: event.params.id,
    topics: STAFF_ROLES.map(roleTopic),
  });
});

exports.onRequestStatusChanged = onDocumentUpdated(
    "requests/{id}",
    async (event) => {
      const before = event.data.before.data();
      const after = event.data.after.data();
      if (!before || !after || before.status === after.status) return;
      if (!after.createdByEmail) return;

      const message = STATUS_MESSAGES[after.status];
      if (!message) return;

      const code = after.code || "";
      await notify({
        title: message.title(code),
        body: message.body(after.title || "your request"),
        type: message.type,
        requestId: event.params.id,
        topics: [userTopic(after.createdByEmail)],
        pushOnly: true,
      });
    },
);
