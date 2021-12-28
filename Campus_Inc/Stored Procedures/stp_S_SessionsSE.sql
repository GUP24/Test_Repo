CREATE PROCEDURE stage.stp_S_SessionsSE
	@SessionID		uniqueidentifier

AS

/********************************************************************************
FOR:			stp_S_SessionsSE
DATE CREATED:	4/15/2010
AUTHOR: 		Carlis Knight
PURPOSE:		Get Session Data

DATE		MODIFIED BY	DESCRIPTION
***********************************************************************************/

SET NOCOUNT ON

SELECT	SessionData
FROM 	SessionsSE
WHERE	SessionID = @SessionID
		AND SessionLastAccessed >= DATEADD(minute, -(20), GETDATE())
		AND SessionData IS NOT NULL