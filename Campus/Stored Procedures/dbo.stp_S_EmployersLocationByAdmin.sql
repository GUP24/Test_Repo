CREATE PROCEDURE stage.stp_S_EmployersLocationByAdmin
	@EmployersID int,
	@AdministrationID int

AS

/********************************************************************************
FOR:			stp_S_EmployersLocationByAdmin
DATE CREATED:	6/1/2009
AUTHOR: 		Carlis Knight
PURPOSE:		Get all locations for an admin

DATE		MODIFIED BY	DESCRIPTION
***********************************************************************************/

SET NOCOUNT ON

SELECT	el.*
FROM	EmployersLocation el
		INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID
WHERE	el.EmployersID = @EmployersID
		AND AdministrationID = @AdministrationID
ORDER BY Name
