.pragma library

// Coordinates are local to the shell's tall bar window; only barThickness is
// the visible edge. Popup windows do not start after the reserved popout area.
function popupRect(position, windowWidth, windowHeight, popupWidth, popupHeight, barThickness, edgeGap) {
  if (position === "bottom") return { x: Math.round((windowWidth - popupWidth) / 2), y: windowHeight - barThickness - popupHeight - edgeGap }
  if (position === "left") return { x: barThickness + edgeGap, y: Math.round((windowHeight - popupHeight) / 2) }
  if (position === "right") return { x: windowWidth - barThickness - popupWidth - edgeGap, y: Math.round((windowHeight - popupHeight) / 2) }
  return { x: Math.round((windowWidth - popupWidth) / 2), y: barThickness + edgeGap }
}

function noticeRect(position, windowWidth, windowHeight, popupWidth, popupHeight, barThickness, shadowMargin) {
  return popupRect(position, windowWidth, windowHeight, popupWidth, popupHeight, barThickness, 9 - shadowMargin)
}
