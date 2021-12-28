SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/*
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_MigrationJob]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_MigrationJob]
GO
*/
-- EXEC dba.StageToDBO
/*
Status values
0 - Scheduled
1 - Active
2 - Complete
3 - Error
*/

Create Procedure Stage.stp_U_MigrationJob		@CNFSynchJobID int,
												@CNFSynchScheduledDate datetime,
												@CNFSourceServerID int,
												@CNFDestServerID int,
												@CNFSynchStatus int,
												@CNFEmailID varchar(100),
												@AuditLogonID int,
												@ReturnCode int Output

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/16/2003
	Created By			: Steven C
	Description			: This Procedure Updates a Migration Job from the Config Migration pages.

	Modification Date	: 06/03/2009
	Modified By			: Bobby Viall
	Description			: Added DataChangeDate = GetDate()
**/

/** Test Variable Definition
Declare @LogonID int
Declare @CNFFunctionalityID int
Set @LogonID = 1
Set @CNFFunctionalityID = 1
End Test Variable Definition **/

	Set @ReturnCode = 0

	update	CNF_SynchronizationJob
	Set 	CNFSynchScheduledDate	= @CNFSynchScheduledDate,
			CNFSourceServerID		= @CNFSourceServerID,
			CNFDestServerID			= @CNFDestServerID,
			CNFSynchStatus			= @CNFSynchStatus,
			CNFEmailID				= @CNFEmailID,
			DataChangeDate			= GetDate(),
			AuditLogonID			= @AuditLogonID
	where	CNFSynchJobID			= @CNFSynchJobID

	If @@Error <> 0
		Set @ReturnCode = -1


GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/*
Grant Execute on stp_U_MigrationJob to configuser
GO
*/