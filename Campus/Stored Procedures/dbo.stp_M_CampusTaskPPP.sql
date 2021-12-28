if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_CampusTaskPPP]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_CampusTaskPPP]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [dbo].[stp_M_CampusTaskPPP]
@bitPPPStatus bit,
@intAuditLogonID int = -99
AS


/********************************************************************************
FOR:		Stored procedure to start / stop PPP.  Only called from the Query analyzer.
CAMPUS VERSION: [7.33729]
DATE CREATED:	[9/14/2006]
AUTHOR: 	[Richard W Collins]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________


********************************************************************************/

SET NOCOUNT ON


UPDATE	CT
SET		LastRunStatus = CASE WHEN @bitPPPStatus = 0 THEN 99 ELSE 2 END,
		AuditLogonID = @intAuditLogonID
FROM	CampusTask CT
WHERE	CT.TaskID = 26


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

