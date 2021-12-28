SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_MigrationJobFeature]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_MigrationJobFeature]
GO

/*
Status values
0 - Scheduled
1 - Active
2 - Complete
3 - Error
*/

CREATE Procedure stp_I_MigrationJobFeature	@CNFSynchJobID int,
						@CNFFeatureID int,
						@CNFEmployersID int,
						@CNFGroupID int,
						@CNFProductsID int,
						@CNFOptionsID int,
						@CNFStatus int,
						@AuditLogonID int,
						@ReturnCode int Output,
						@NewID int Output

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/16/2003
	Created By		: Steven C
	Description		: This Procedure Inserts a Migration Feature from the Config Migration pages.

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

	Set @NewID = 0
	Set @ReturnCode = 0

	Select @NewID = Max(CNFSynchFeatureID) + 1 From CNF_SynchronizationFeature
	if @NewID Is Null
		Set @NewID = 1

	insert into CNF_SynchronizationFeature (CNFSynchFeatureID, CNFSynchJobID, CNFFeatureID, CNFEmployersID, CNFGroupID, CNFProductsID, CNFOptionsID, CNFStatus, AuditLogonID)
		Values (@NewID, @CNFSynchJobID, @CNFFeatureID, @CNFEmployersID, @CNFGroupID, @CNFProductsID, @CNFOptionsID, @CNFStatus, @AuditLogonID)
	If @@Error <> 0
		Set @ReturnCode = -1
GO

SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_I_MigrationJobFeature to configuser
GO