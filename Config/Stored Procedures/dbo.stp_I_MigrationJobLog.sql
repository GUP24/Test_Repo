SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_MigrationJobLog]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_MigrationJobLog]
GO


/*
Status values
0 - Scheduled
1 - Active
2 - Complete
3 - Error
*/

Create Procedure stp_I_MigrationJobLog		@CNFSynchJobID int,
						@CNFSynchFeatureID int,
						@CNFSynchMigrationTable varchar(100),
						@CNFProcedureName varchar(100),
						@CNFMessage varchar(2000),
						@AuditLogonID int
AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 8/4/2003
	Created By		: Steven C
	Description		: This Procedure Inserts a Migration Job Log row.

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


	insert	CNF_SynchronizationLog
		(CNFSynchJobID, CNFSynchFeatureID, CNFSynchMigrationTable, CNFProcedureName, CNFMessage, DataChangeDate, AuditLogonID) values
		(@CNFSynchJobID, @CNFSynchFeatureID, @CNFSynchMigrationTable, @CNFProcedureName, @CNFMessage, GetDate(), @AuditLogonID)

GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_I_MigrationJobLog to configuser
GO