SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_MigrationJob]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_MigrationJob]
GO


/*
Status values
0 - Scheduled
1 - Active
2 - Complete
3 - Error
*/

Create Procedure stp_I_MigrationJob		@CNFSynchScheduledDate varchar(50),
						@CNFSourceServerID int,
						@CNFDestServerID int,
						@CNFSynchStatus int,
						@CNFEmailID varchar(100),
						@AuditLogonID int,
						@ReturnCode int Output,
						@NewID int Output

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/16/2003
	Created By		: Steven C
	Description		: This Procedure Inserts a Migration Job from the Config Migration pages.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @LogonID int
Declare @CNFFunctionalityID int
Set @LogonID = 1
Set @CNFFunctionalityID = 1
End Test Variable Definition **/

	Set @ReturnCode = 0
	Set @NewID = 0

	Select @NewID = Max(CNFSynchJobID) + 1 from CNF_SynchronizationJob
	if @NewID Is Null
		Set @NewID = 1

	insert into CNF_SynchronizationJob (CNFSynchJobID, CNFSynchScheduledDate, CNFSourceServerID, CNFDestServerID,
					    CNFSynchStatus, CNFEmailID, AuditLogonID)
					   Values
					   (@NewID, @CNFSynchScheduledDate, @CNFSourceServerID, @CNFDestServerID,
					    @CNFSynchStatus, @CNFEmailID, @AuditLogonID)

	If @@Error <> 0
		Set @ReturnCode = -1


GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_I_MigrationJob to configuser
GO