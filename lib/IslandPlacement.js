.pragma library

// Popup coordinates in the bar window's local geometry. Top and left bars
// attach at their outer edges; bottom and right bars use the popup's far edge.
function popupRect(position, barWidth, barHeight, popupWidth, popupHeight, edgeGap) {
  if (position === "bottom") return { x: Math.round((barWidth - popupWidth) / 2), y: -popupHeight }
  if (position === "left") return { x: barWidth + edgeGap, y: Math.round((barHeight - popupHeight) / 2) }
  if (position === "right") return { x: -popupWidth - edgeGap, y: Math.round((barHeight - popupHeight) / 2) }
  return { x: Math.round((barWidth - popupWidth) / 2), y: barHeight }
}
