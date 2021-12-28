CREATE PROCEDURE stage.stp_S_Administration
	@AdministrationID int

AS

/********************************************************************************
FOR:			stp_S_Administration
DATE CREATED:	5/22/2009
AUTHOR: 		Carlis Knight
PURPOSE:		Get admin details

DATE		MODIFIED BY	DESCRIPTION
***********************************************************************************/

SET NOCOUNT ON

SELECT	*
FROM	Administration
WHERE	AdministrationID = @AdministrationID