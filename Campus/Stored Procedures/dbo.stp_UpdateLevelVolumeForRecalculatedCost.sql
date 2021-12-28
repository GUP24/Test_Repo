if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_UpdateLevelVolumeForRecalculatedCost]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_UpdateLevelVolumeForRecalculatedCost]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_UpdateLevelVolumeForRecalculatedCost
@ProductsID int,
@EmployersID int,
@PersonsCoverageID int,
@RecordID int,
@TableFlag int,
@CYNYFlag int,
@NewVolume decimal(18,2),
@AuditLogonID int
AS

/************************************************************************************************
FOR:		[For updating volume filed at coverage level -- only one volume level assumed]
CAMPUS VERSION: [5.5]
DATE CREATED:	[3/7/2004]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_________________________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
*************************************************************************************************/

If @CYNYFlag = 0 -- CY Tables update
	Begin
	If @TableFlag = 1 
		Begin
		UPDATE PersonsLevelCoverage SET LevelAmount = @NewVolume, AuditLogonID = @AuditLogonID
		WHERE PersonsCoverageID = @PersonsCoverageID 
		AND LevelFlag = (Select LevelFlag From OptionsLevelsText Where LevelTypeFlag in (1,2) And EmployersID = @EmployersID And ProductsID = @ProductsID)
		End
	Else if @TableFlag = 2 
		Begin
		UPDATE AppPersonsLevelCoverage SET LevelAmount = @NewVolume, AuditLogonID = @AuditLogonID
		WHERE PersonsCoverageID = @PersonsCoverageID AND AppPersonCoverageID = @RecordID
		AND LevelFlag = (Select LevelFlag From OptionsLevelsText Where LevelTypeFlag in (1,2) And EmployersID = @EmployersID And ProductsID = @ProductsID)
		End
	Else
		Begin
		UPDATE PendingPersLevelCoverage SET LevelAmount = @NewVolume, AuditLogonID = @AuditLogonID
		WHERE PersonsCoverageID = @PersonsCoverageID AND PendingPersRecordID = @RecordID
		AND LevelFlag = (Select LevelFlag From OptionsLevelsText Where LevelTypeFlag in (1,2) And EmployersID = @EmployersID And ProductsID = @ProductsID)
		End
	End
ELSE -- NY Tables update
	Begin
	If @TableFlag = 1
		Begin
		UPDATE NextYearPersonsLevelCoverage SET LevelAmount = @NewVolume, AuditLogonID = @AuditLogonID
		WHERE PersonsCoverageID = @PersonsCoverageID 
		AND LevelFlag = (Select LevelFlag From NextYearOptionsLevelsText Where LevelTypeFlag in (1,2) And EmployersID = @EmployersID And ProductsID = @ProductsID)
		End
	Else -- @TableFlag = 2
		Begin
		UPDATE NextYearPendingPersLevelCoverage SET LevelAmount = @NewVolume, AuditLogonID = @AuditLogonID
		WHERE PersonsCoverageID = @PersonsCoverageID 
		AND LevelFlag = (Select LevelFlag From NextYearOptionsLevelsText Where LevelTypeFlag in (1,2) And EmployersID = @EmployersID And ProductsID = @ProductsID)
		End
	End

						
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
