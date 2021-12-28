CREATE PROCEDURE stage.stp_S_CarriersByEmployer
	@EmployersID int

AS

/********************************************************************************
FOR:			stp_S_CarriersByEmployer
DATE CREATED:	9/25/2009
AUTHOR: 		Carlis Knight
PURPOSE:		Get a list of carriers used by an employer

DATE		MODIFIED BY	DESCRIPTION
***********************************************************************************/

SET NOCOUNT ON

SELECT	DISTINCT  c.* 
FROM	Carriers c
		INNER JOIN Options o ON o.CarriersID = c.CarriersID 
WHERE	o.EmployersID = @EmployersID