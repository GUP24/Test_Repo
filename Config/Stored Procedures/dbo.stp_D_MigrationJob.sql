SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_MigrationJob]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_MigrationJob]
GO


CREATE Procedure stp_D_MigrationJob		@CNFSynchJobID int,
						@AuditLogonID int,
						@ReturnCode int Output

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/16/2003
	Created By		: Steven C
	Description		: This Procedure Deletes a Migration Job from the Config Migration pages.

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

	Delete from CNF_SynchronizationTableKeys Where CNFSynchFeatureID in (select CNFSynchFeatureID from CNF_SynchronizationFeature where CNFSynchJobID = @CNFSynchJobID)
	Delete from CNF_SynchronizationFeature Where CNFSynchJobID = @CNFSynchJobID
	Delete from CNF_SynchronizationJob Where CNFSynchJobID = @CNFSynchJobID

	If @@Error <> 0
		Set @ReturnCode = -1
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_D_MigrationJob to configuser
GO