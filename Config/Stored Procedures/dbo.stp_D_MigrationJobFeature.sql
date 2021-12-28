SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_MigrationJobFeature]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_MigrationJobFeature]
GO

Create Procedure stp_D_MigrationJobFeature	@CNFSynchFeatureID int,
						@AuditLogonID int,
						@ReturnCode int Output

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/16/2003
	Created By		: Steven C
	Description		: This Procedure Deletes a Migration Job Feature from the Config Migration pages.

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

	delete from CNF_SynchronizationTableKeys where CNFSynchFeatureID = @CNFSynchFeatureID
	delete from CNF_SynchronizationFeature where CNFSynchFeatureID = @CNFSynchFeatureID

	If @@Error <> 0
		Set @ReturnCode = -1


GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_D_MigrationJobFeature to configuser
GO