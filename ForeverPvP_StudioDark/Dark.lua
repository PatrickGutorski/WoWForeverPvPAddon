local addon,D=...
D.title,D.displayTitle,D.caption,D.icon="StudioDark","Studio Dark","Original game fonts","Play"
-- Leave the font unset to follow Original, including localized client fonts.
D.plainSearch=true
D.palette={
    bg="121620",card="1A202E",nav="0C101A",raised="21293A",track="333F57",hover="26304A",
    text="F1F4FF",sub="C7CFE2",dim="9AA9C5",accent="ACB4FF",active="2A3057",dark="0B1020",
    violet="C7C9FF",blue="79BDFF",red="FF879C",mint="63DEB7",gold="FFCA75",timerGold="FFD28C",
    line="283043",faint="191F2D",paper="232B47",soft="8E97EB",sky="DCE5FB",
    primary="6260DB",tab="37415C",inactive="626D86",winFill="143B36",lossFill="482537",shade="10162D",
}
if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D,"studio")
else print(addon.." requires the matching Forever PvP core.") end
