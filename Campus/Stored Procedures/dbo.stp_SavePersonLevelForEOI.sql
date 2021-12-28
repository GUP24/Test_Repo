
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_SavePersonLevelForEOI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_SavePersonLevelForEOI]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_SavePersonLevelForEOI
@PersonsCoverageID int,
@PendingPersRecordID int,
@PersonsID int,
@EmployersID int,
@OptionsID int,
@ProductsID int,
@AuditLogonID int,
@LevelVolume decimal(18,2),
@LevelString varchar(100),
@intCode int output

AS

/********************************************************************************
FOR:		Current year Person level Save
CAMPUS VERSION: 5.0
DATE CREATED:	12/02/2002
AUTHOR: 	Pradeep kumar				

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
2/22/204	SD		Insert new rec into PendingPersLevelCov Table
********************************************************************************/
Set nocount on

Declare @Level1ID int, @Level2ID int, @Level3ID int, @Level4ID int, @Level5ID int, @Level6ID int, 
@Level7ID int, @Level8ID int, @Level9ID int, @SaveVolume decimal(18,2), @NbOFLevel int 

--Select '@LevelString', @LevelString
Select @NbOFLevel = CreditCostFlag from Options where OptionsID = @OptionsID and EmployersID = @EmployersID 
Select @Level1ID =0, @Level2ID =0, @Level3ID =0, @Level4ID =0, @Level5ID =0, @Level6ID =0, @Level7ID =0, @Level8ID =0, @Level9ID =0

if Len(@LevelString) > 0 

	Begin
	--Select '1PL'
	exec dbo.stp_ParseStringForOptionLevel @LevelString , @Level1ID output, @Level2ID output, @Level3ID output, 
	@Level4ID output, @Level5ID output, @Level6ID output, @Level7ID output, @Level8ID output, @Level9ID output
--	Select @Level1ID , @Level2ID , @Level3ID , @Level4ID , @Level5ID , @Level6ID , @Level7ID , @Level8ID , @Level9ID 

--**************************************For Options Level 1 Save 
	if @Level1ID > 0 
		Begin
		-- Check for Level support volume or coverage amount or not
		if (Select LevelTypeFlag from OptionsLevelsText where OptionsID = @OptionsID and ProductsID = @ProductsID 
			and EmployersID = @EmployersID and LevelFlag = 1) > 0
			Begin
			Set @SaveVolume = @LevelVolume
			End 
		Else
			Begin
			Set @SaveVolume = 0
			End
		-- Check level information is present in AppPersonsLevels table.
		--select 'PCID', @PersonsCoverageID, 'AppPCID', @PendingPersRecordID, 'EMP', @EmployersID, 'PID', @PersonsID, 'LID', @Level1ID, 'f', 1, 'VOL', @SaveVolume, @AuditLogonID
		if (Select count(*) from PendingPersLevelCoverage where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID 
			and LevelFlag = 1 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			--Select '1Upd'
			Update PendingPersLevelCoverage set OptionsLevelsID = @Level1ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID and 
			LevelFlag = 1 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			--Select '1Ins'
			Insert Into PendingPersLevelCoverage (PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @PendingPersRecordID,
			@EmployersID, @PersonsID, @Level1ID, 1, @SaveVolume, @AuditLogonID)
			End
		Set @intCode = @@Error
		if @intCode > 0 
			Return
		End
	Else
		Begin
		if @NbOFLevel > 0 
			Begin
			Set @intCode = 1
			Return 
			End
		else
			Begin
			Set @intCode = 0
			Return
			End
		End
--***************************************************	For Options Level 2 Save 
	if @Level2ID > 0 
		Begin
		-- Check for Level support volume or coverage amount or not
		if (Select LevelTypeFlag from OptionsLevelsText where OptionsID = @OptionsID and ProductsID = @ProductsID 
			and EmployersID = @EmployersID and LevelFlag = 2) > 0
			Begin
			Set @SaveVolume = @LevelVolume
			End 
		Else
			Begin
			Set @SaveVolume = 0
			End
		-- Check level information is present in AppPersonsLevels table.
		if (Select count(*) from PendingPersLevelCoverage where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID 
			and LevelFlag = 2 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update PendingPersLevelCoverage set OptionsLevelsID = @Level2ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID and 
			LevelFlag = 2 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into PendingPersLevelCoverage (PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @PendingPersRecordID,
			@EmployersID, @PersonsID, @Level2ID, 2, @SaveVolume, @AuditLogonID)
			End
		Set @intCode = @@Error
		if @intCode > 0 
			Return
		End
	Else
		Begin
		if @NbOFLevel > 1 
			Begin
			Set @intCode = 1
			Return 
			End
		else
			Begin
			Set @intCode = 0
			Return
			End
		End
--***************************************************	For Options Level 3 Save 
	if @Level3ID > 0 
		Begin
		-- Check for Level support volume or coverage amount or not
		if (Select LevelTypeFlag from OptionsLevelsText where OptionsID = @OptionsID and ProductsID = @ProductsID 
			and EmployersID = @EmployersID and LevelFlag = 3) > 0
			Begin
			Set @SaveVolume = @LevelVolume
			End 
		Else
			Begin
			Set @SaveVolume = 0
			End
		-- Check level information is present in AppPersonsLevels table.
		if (Select count(*) from PendingPersLevelCoverage where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID 
			and LevelFlag = 3 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update PendingPersLevelCoverage set OptionsLevelsID = @Level3ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID and 
			LevelFlag = 3 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into PendingPersLevelCoverage (PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @PendingPersRecordID,
			@EmployersID, @PersonsID, @Level3ID, 3, @SaveVolume, @AuditLogonID)
			End
		Set @intCode = @@Error
		if @intCode > 0 
			Return
		End
	Else
		Begin
		if @NbOFLevel > 2 
			Begin
			Set @intCode = 1
			Return 
			End
		else
			Begin
			Set @intCode = 0
			Return
			End
		End
--***************************************************	For Options Level 4 Save 
	if @Level4ID > 0 
		Begin
		-- Check for Level support volume or coverage amount or not
		if (Select LevelTypeFlag from OptionsLevelsText where OptionsID = @OptionsID and ProductsID = @ProductsID 
			and EmployersID = @EmployersID and LevelFlag = 4) > 0
			Begin
			Set @SaveVolume = @LevelVolume
			End 
		Else
			Begin
			Set @SaveVolume = 0
			End
		-- Check level information is present in AppPersonsLevels table.
		if (Select count(*) from PendingPersLevelCoverage where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID 
			and LevelFlag = 4 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update PendingPersLevelCoverage set OptionsLevelsID = @Level4ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID and 
			LevelFlag = 4 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into PendingPersLevelCoverage (PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @PendingPersRecordID,
			@EmployersID, @PersonsID, @Level4ID, 4, @SaveVolume, @AuditLogonID)
			End
		Set @intCode = @@Error
		if @intCode > 0 
			Return
		End
	Else
		Begin
		if @NbOFLevel > 3 
			Begin
			Set @intCode = 1
			Return 
			End
		else
			Begin
			Set @intCode = 0
			Return
			End
		End
--***************************************************	For Options Level 5 Save 
	if @Level5ID > 0 
		Begin
		-- Check for Level support volume or coverage amount or not
		if (Select LevelTypeFlag from OptionsLevelsText where OptionsID = @OptionsID and ProductsID = @ProductsID 
			and EmployersID = @EmployersID and LevelFlag = 5) > 0
			Begin
			Set @SaveVolume = @LevelVolume
			End 
		Else
			Begin
			Set @SaveVolume = 0
			End
		-- Check level information is present in AppPersonsLevels table.
		if (Select count(*) from PendingPersLevelCoverage where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID 
			and LevelFlag = 5 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update PendingPersLevelCoverage set OptionsLevelsID = @Level5ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID and 
			LevelFlag = 5 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into PendingPersLevelCoverage (PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @PendingPersRecordID,
			@EmployersID, @PersonsID, @Level5ID, 5, @SaveVolume, @AuditLogonID)
			End
		Set @intCode = @@Error
		if @intCode > 0 
			Return
		End
	Else
		Begin
		if @NbOFLevel > 4 
			Begin
			Set @intCode = 1
			Return 
			End
		else
			Begin
			Set @intCode = 0
			Return
			End
		End
--***************************************************	For Options Level 6 Save 
	if @Level6ID > 0 
		Begin
		-- Check for Level support volume or coverage amount or not
		if (Select LevelTypeFlag from OptionsLevelsText where OptionsID = @OptionsID and ProductsID = @ProductsID 
			and EmployersID = @EmployersID and LevelFlag = 6) > 0
			Begin
			Set @SaveVolume = @LevelVolume
			End 
		Else
			Begin
			Set @SaveVolume = 0
			End
		-- Check level information is present in AppPersonsLevels table.
		if (Select count(*) from PendingPersLevelCoverage where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID 
			and LevelFlag = 6 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update PendingPersLevelCoverage set OptionsLevelsID = @Level6ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID and 
			LevelFlag = 6 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into PendingPersLevelCoverage (PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @PendingPersRecordID,
			@EmployersID, @PersonsID, @Level6ID, 6, @SaveVolume, @AuditLogonID)
			End
		Set @intCode = @@Error
		if @intCode > 0 
			Return
		End
	Else
		Begin
		if @NbOFLevel > 5 
			Begin
			Set @intCode = 1
			Return 
			End
		else
			Begin
			Set @intCode = 0
			Return
			End
		End
--***************************************************	For Options Level 7 Save 
	if @Level7ID > 0 
		Begin
		-- Check for Level support volume or coverage amount or not
		if (Select LevelTypeFlag from OptionsLevelsText where OptionsID = @OptionsID and ProductsID = @ProductsID 
			and EmployersID = @EmployersID and LevelFlag = 7) > 0
			Begin
			Set @SaveVolume = @LevelVolume
			End 
		Else
			Begin
			Set @SaveVolume = 0
			End
		-- Check level information is present in AppPersonsLevels table.
		if (Select count(*) from PendingPersLevelCoverage where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID 
			and LevelFlag = 7 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update PendingPersLevelCoverage set OptionsLevelsID = @Level7ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID and 
			LevelFlag = 7 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into PendingPersLevelCoverage (PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @PendingPersRecordID,
			@EmployersID, @PersonsID, @Level7ID, 7, @SaveVolume, @AuditLogonID)
			End
		Set @intCode = @@Error
		if @intCode > 0 
			Return
		End
	Else
		Begin
		if @NbOFLevel > 6 
			Begin
			Set @intCode = 1
			Return 
			End
		else
			Begin
			Set @intCode = 0
			Return
			End
		End
--***************************************************	For Options Level 8 Save 
	if @Level8ID > 0 
		Begin
		-- Check for Level support volume or coverage amount or not
		if (Select LevelTypeFlag from OptionsLevelsText where OptionsID = @OptionsID and ProductsID = @ProductsID 
			and EmployersID = @EmployersID and LevelFlag = 8) > 0
			Begin
			Set @SaveVolume = @LevelVolume
			End 
		Else
			Begin
			Set @SaveVolume = 0
			End
		-- Check level information is present in AppPersonsLevels table.
		if (Select count(*) from PendingPersLevelCoverage where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID 
			and LevelFlag = 8 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update PendingPersLevelCoverage set OptionsLevelsID = @Level8ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID and 
			LevelFlag = 8 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into PendingPersLevelCoverage (PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @PendingPersRecordID,
			@EmployersID, @PersonsID, @Level8ID, 8, @SaveVolume, @AuditLogonID)
			End
		Set @intCode = @@Error
		if @intCode > 0 
			Return
		End
	Else
		Begin
		if @NbOFLevel > 7 
			Begin
			Set @intCode = 1
			Return 
			End
		else
			Begin
			Set @intCode = 0
			Return
			End
		End
--***************************************************	For Options Level 9 Save 
	if @Level9ID > 0 
		Begin
		-- Check for Level support volume or coverage amount or not
		if (Select LevelTypeFlag from OptionsLevelsText where OptionsID = @OptionsID and ProductsID = @ProductsID 
			and EmployersID = @EmployersID and LevelFlag = 9) > 0
			Begin
			Set @SaveVolume = @LevelVolume
			End 
		Else
			Begin
			Set @SaveVolume = 0
			End
		-- Check level information is present in AppPersonsLevels table.
		if (Select count(*) from PendingPersLevelCoverage where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID 
			and LevelFlag = 9 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update PendingPersLevelCoverage set OptionsLevelsID = @Level9ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and PendingPersRecordID = @PendingPersRecordID and 
			LevelFlag = 9 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into PendingPersLevelCoverage (PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @PendingPersRecordID,
			@EmployersID, @PersonsID, @Level9ID, 9, @SaveVolume, @AuditLogonID)
			End
		Set @intCode = @@Error
		if @intCode > 0 
			Return
		End
	Else
		Begin
		if @NbOFLevel > 8 
			Begin
			Set @intCode = 1
			Return 
			End
		else
			Begin
			Set @intCode = 0
			Return
			End
		End

	End



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
