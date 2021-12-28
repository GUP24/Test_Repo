SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/*
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_MigrationJobFeature]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_MigrationJobFeature]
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

Create Procedure Stage.stp_U_MigrationJobFeature	@CNFSynchFeatureID int,
													@CNFSynchJobID int,
													@CNFFeatureID int,
													@CNFEmployersID int,
													@CNFGroupID int,
													@CNFProductsID int,
													@CNFOptionsID int,
													@CNFStatus int,
													@AuditLogonID int,
													@ReturnCode int Output

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/16/2003
	Created By			: Steven C
	Description			: This Procedure Inserts a Migration Job from the Config Migration pages.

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

	update	CNF_SynchronizationFeature
	set		CNFSynchJobID		= @CNFSynchJobID,
			CNFFeatureID		= @CNFFeatureID,
			CNFEmployersID		= @CNFEmployersID,
			CNFGroupID			= @CNFGroupID,
			CNFProductsID		= @CNFProductsID,
			CNFOptionsID		= @CNFOptionsID,
			CNFStatus			= @CNFStatus,
			DataChangeDate		= GetDate(),
			AuditLogonID		= @AuditLogonID
	where	CNFSynchFeatureID	= @CNFSynchFeatureID

	If @@Error <> 0
		Set @ReturnCode = -1


GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/*
Grant Execute on stp_U_MigrationJobFeature to configuser
GO
*/