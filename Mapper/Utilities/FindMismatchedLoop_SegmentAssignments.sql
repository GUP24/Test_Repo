declare @intJobsID int
set @intJobsID = 488

-- View All
select L.LoopNumber, L.LoopName, S.SegmentName, JL.ActiveLoop, JS.ActiveSegment
from mapLoop L
join mapLoopSegment LS on LS.mapLoopID = L.mapLoopID 
join mapSegment S on LS.mapSegmentID = S.mapSegmentID
join mapJobsLoop JL on JL.mapLoopID = L.mapLoopID 
join mapJobsSegment JS on JS.mapSegmentID = S.mapSegmentID
where JL.mapjobsID = @intJobsID and JS.mapJobsID = @intJobsID
order by L.mapLoopID, LS.ProcessOrder

-- View mis-matched loops and segments
select a.mapLoopID, a.LoopName
from 
(
	select  L.mapLoopID, L.LoopNumber, L.LoopName, S.SegmentName, 
		JL.ActiveLoop, JS.ActiveSegment
	from mapLoop L
	join mapLoopSegment LS on LS.mapLoopID = L.mapLoopID 
	join mapSegment S on LS.mapSegmentID = S.mapSegmentID
	join mapJobsLoop JL on JL.mapLoopID = L.mapLoopID 
	join mapJobsSegment JS on JS.mapSegmentID = S.mapSegmentID
	where JL.mapjobsID = @intJobsID and JS.mapJobsID = @intJobsID
) a 
group by a.mapLoopID, a.LoopName, a.ActiveLoop
having a.ActiveLoop = 0 and sum(a.ActiveSegment) > 1