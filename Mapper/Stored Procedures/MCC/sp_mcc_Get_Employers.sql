CREATE PROCEDURE stage.sp_mcc_Get_Employers
(
	@bitActiveJobs bit,
	@intJobID int = null
)
AS

/******************************************************************
Purpose : This Proc will get a list of employers and business areas

Inputs	:

Returns	:

Authors	: Jeremy Gannaway  10/16/2012

History	:

Notes	:

*******************************************************************/

SELECT DISTINCT 
	--'[' + B.mapBusinessAreaShortName + '] [' + E.EmployerName + '] [' + CONVERT(varchar, E.mapEmployersID) + ']' as EmpDisplay
	CAST ('[' + IsNull (B.mapBusinessAreaShortName,B2.mapBusinessAreaShortName) + '] ' + E.EmployerName + '' as char(50)) + ' [' + CONVERT(varchar, E.mapEmployersID) + ']' as EmpDisplay
	,E.mapEmployersID 
	,E.EmployerName 
	,IsNull (B.mapBusinessAreaID, B2.mapBusinessAreaID) As mapBusinessAreaID 
	,IsNull (B.mapBusinessAreaShortName,B2.mapBusinessAreaShortName) As mapBusinessAreaShortName
FROM mapEmployers E
	INNER JOIN mapJobs J
		ON E.mapEmployersID = J.mapEmployersID
	LEFT JOIN mapInterfaceTypes I
		ON ISNULL(J.mapInterfaceTypeID, -1) = I.mapInterfaceTypeID
	LEFT JOIN mapBusinessAreas B
		ON I.mapBusinessAreaID = B.mapBusinessAreaID
	LEFT JOIN mapBusinessAreas B2
		ON B2.mapBusinessAreaID = -1
WHERE ((@bitActiveJobs = 1 AND J.ActiveJob = 1) OR (@bitActiveJobs = 0))
	AND ((@intJobID IS NULL) OR (J.mapJobsID = @intJobID))
ORDER BY EmpDisplay

RETURN


go
dba.stagetodbo
go
