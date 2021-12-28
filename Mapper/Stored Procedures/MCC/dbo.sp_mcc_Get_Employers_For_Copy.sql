CREATE PROCEDURE stage.sp_mcc_Get_Employers_For_Copy

AS

/******************************************************************
Purpose : This Proc will get a list of employers and business areas

Inputs	:

Returns	:

Authors	: Jeremy Gannaway  05/05/2013

History	:

Notes	:

*******************************************************************/

SELECT DISTINCT 	
	CAST ('[' + ISNULL(B.mapBusinessAreaShortName,' NO JOBS ') + '] ' + E.EmployerName + '' as char(50)) + ' [' + CONVERT(varchar, E.mapEmployersID) + ']' as EmpDisplay
	,E.mapEmployersID 
	,E.EmployerName 
	,B.mapBusinessAreaID 
	,B.mapBusinessAreaShortName
FROM mapEmployers E
	LEFT JOIN mapJobs J
		ON E.mapEmployersID = J.mapEmployersID
	LEFT JOIN mapInterfaceTypes I		
		ON J.mapInterfaceTypeID = I.mapInterfaceTypeID
	LEFT JOIN mapBusinessAreas B
		ON I.mapBusinessAreaID= B.mapBusinessAreaID
ORDER BY EmpDisplay

RETURN

GO

EXEC DBA.StageToDbo

GO
