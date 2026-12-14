// Leave dialogs, keyboard focus and chart scrolling undisturbed.
setInterval(() => {
    const status = document.getElementById("av-status");
    if (document.hidden || !document.getElementById("av-live")?.checked ||
        document.querySelector(".modal.in, .modal.show") ||
        status?.contains(document.activeElement) ||
        status?.querySelector(".av-chart")?.scrollLeft ||
        status?.querySelector(".av-table-scroll")?.scrollLeft) {
        return;
    }
    document.getElementById("av-refresh")?.click();
}, 30000);
