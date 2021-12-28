
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetPersonLevelEOI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetPersonLevelEOI]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_GetPersonLevelEOI
	@PersonsCoverageID int, 
	@AppPersonsRecordID int, 
	@CYOptionsID int,
	@PersonsID int, 
	@EmployersID int,
	@OptionsID int,
	@ProductsID int,
	@LevelVolume int, 
	@LevelString varchar(100), 
	@EOILevelFlag int output, -- 0: no eoi rec, 1: need eoi rec
	@AppLevelFlag int output, -- 0: no app rec, 1: need app rec 
	@NewLevelVolume int output, -- new approved volume
	@intCode int output
AS

/********************************************************************************
FOR:		[To find EOI requirement for coverage level record]
CAMPUS VERSION: [5.5]
DATE CREATED:	[2/18/2004]
AUTHOR: 	[Sdarisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
5/9/2004	yogesh			in case the ee is a new hire then increase\decrease req eoi should not be applicable
********************************************************************************/
/**


declare	@PersonsCoverageID int, 
	@AppPersonsRecordID int, 
	@CYOptionsID int,
	@PersonsID int, 
	@EmployersID int,
	@OptionsID int,
	@ProductsID int,
	@LevelVolume int, 
	@LevelString varchar(100), 
	@EOILevelFlag int , -- 0: no eoi rec, 1: need eoi rec
	@AppLevelFlag int , -- 0: no app rec, 1: need app rec 
	@NewLevelVolume int , -- new approved volume
	@intCode int 


set @PersonsCoverageID  = null
set	@AppPersonsRecordID  = -1
set	@CYOptionsID = null
set	@PersonsID  = 216670
set	@EmployersID  = 71
set	@OptionsID = 4895
set	@ProductsID  = 1227
set	@LevelVolume  = 1000
set	@LevelString  = '38:42:46'

**/
Declare @Level1ID int, @Level2ID int, @Level3ID int, @Level4ID int, @Level5ID int, @Level6ID int, @Level7ID int, @Level8ID int, @Level9ID int
Declare @CVolume decimal(18,2), @COptionsLevelsID int, @HireDate smalldatetime, @today smalldatetime, @GracePeriod int, @NewHireFlag int, 
	@CYOptoutFlag int, @NbOFLevel int, @LevelTypeFlag int, @EOIProcessFlag int, @EOIAmountFlag int, @EOIPermittedAmount decimal(18,2), 
	@NewHireEOIPermittedAmount decimal(18,2), @SaveVolume int, @AuditLogonID int

Select @NbOFLevel = CreditCostFlag from Options where OptionsID = @OptionsID and EmployersID = @EmployersID 
Select @Level1ID =0, @Level2ID =0, @Level3ID =0, @Level4ID =0, @Level5ID =0, @Level6ID =0, @Level7ID =0, @Level8ID =0, @Level9ID =0

exec dbo.stp_ParseStringForOptionLevel @LevelString , @Level1ID output, @Level2ID output, @Level3ID output, 
@Level4ID output, @Level5ID output, @Level6ID output, @Level7ID output, @Level8ID output, @Level9ID output

--select @level1ID,@level2ID,@Level3ID

SET	@EOILevelFlag = 0
SET	@AppLevelFlag = 1 -- default set to goto app table
SET	@NewLevelVolume = 0
SET	@intCode = 0
SET	@NewHireFlag = 0
SET	@today = convert(varchar, getdate(), 101)

SELECT	@HireDate = HireDate
FROM	Persons
WHERE	PERSONSID = @PersonsID

SELECT	@GracePeriod = GracePeriod
FROM	EmployersEvents
WHERE	EmployersID = @EmployersID AND eeEventsID = 1

If datediff(dd, dateadd(dd,@GracePeriod, @HireDate), @today) < 0
	SET @NewHireFlag = 1

If @CYOptionsID IS NULL -- no cy benefit
	Begin
	SET @CYOptionsID = 0
	SET @CYOptoutFlag = 1
	End
Else
	Begin
	SELECT 	@CYOptoutFlag = OptoutFlag
	FROM	Options
	WHERE	OptionsID = @CYOptionsID
	End

If LEN(@LevelString) > 0
Begin
--**************************************For Options Level 1
if @Level1ID > 0 
	Begin
	If @AppPersonsRecordID > 0
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = APC.Volume, 
					@COptionsLevelsID = APLC.OptionsLevelsID
				FROM	AppPersonCoverage APC
					INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
				WHERE	APC.AppPersonRecordID = @AppPersonsRecordID AND APC.PersonsCoverageID = @PersonsCoverageID
					AND APLC.LevelFlag = 1
				End
			Else	-- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
	Else
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = PC.Volume,  
					@COptionsLevelsID = PLC.OptionsLevelsID
				FROM	PersonCoverage PC
					INNER JOIN PersonsLevelCoverage PLC ON PLC.PersonsCoverageID = PC.PersonsCoverageID
				WHERE	PC.PersonsCoverageID = @PersonsCoverageID
					AND PLC.LevelFlag = 1
				End
			Else -- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
--select '1.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	OptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 1
--select '2.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		if @NewHireFlag = 1
			Set @COptionsLevelsID = @Level1ID
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '3.@Level1ID:', @Level1ID, '-@COptionsLevelsID:', @COptionsLevelsID
			If @Level1ID > @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
			If @Level1ID < @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else -- both increase and decrease requires EOI
			Begin
			If @Level1ID <> @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		End
	Else -- cov amt level
		Begin
		If @NewHireFlag = 1 -- New Hire, consider NewHireEOIPermitted Amount
			SET @EOIPermittedAmount = @NewHireEOIPermittedAmount

		If @EOIAmountFlag = 0
			Begin
			SET @NewLevelVolume = @LevelVolume		
			End
		Else if @EOIAmountFlag = 1 -- GI Permitted, any thing greater req EOI
			Begin
			If @CVolume >= @EOIPermittedAmount 
				Begin
				If @LevelVolume > @CVolume
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else if @CVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else	-- @CVolume = @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
			If @LevelVolume > @CVolume + @EOIPermittedAmount
				Begin
				SET @EOILevelFlag = 1
				SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
				return
				End
			End

		End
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
	If @AppPersonsRecordID > 0
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = APC.Volume, 
					@COptionsLevelsID = APLC.OptionsLevelsID
				FROM	AppPersonCoverage APC
					INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
				WHERE	APC.AppPersonRecordID = @AppPersonsRecordID AND APC.PersonsCoverageID = @PersonsCoverageID
					AND APLC.LevelFlag = 2
				End
			Else	-- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
	Else
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = PC.Volume,  
					@COptionsLevelsID = PLC.OptionsLevelsID
				FROM	PersonCoverage PC
					INNER JOIN PersonsLevelCoverage PLC ON PLC.PersonsCoverageID = PC.PersonsCoverageID
				WHERE	PC.PersonsCoverageID = @PersonsCoverageID
					AND PLC.LevelFlag = 2
				End
			Else -- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
--select '21.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	OptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 2
--select '22.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		if @NewHireFlag = 1
			Set @COptionsLevelsID = @Level1ID
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '23.@Level2ID:', @Level2ID
			If @Level2ID > @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
--select '24.@Level2ID:', @Level2ID
			If @Level2ID < @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else -- both increase and decrease requires EOI
			Begin
			If @Level2ID <> @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		End
	Else -- cov amt level
		Begin
		If @NewHireFlag = 1 -- New Hire, consider NewHireEOIPermitted Amount
			SET @EOIPermittedAmount = @NewHireEOIPermittedAmount

		If @EOIAmountFlag = 0
			Begin
			SET @NewLevelVolume = @LevelVolume		
			End
		Else if @EOIAmountFlag = 1 -- GI Permitted, any thing greater req EOI
			Begin
			If @CVolume >= @EOIPermittedAmount 
				Begin
				If @LevelVolume > @CVolume
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else if @CVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else	-- @CVolume = @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
			If @LevelVolume > @CVolume + @EOIPermittedAmount
				Begin
				SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
				SET @EOILevelFlag = 1
				return
				End
			End

		End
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
--select @EOILevelFlag , @AppLevelFlag , @NewLevelVolume , @intCode 


--***************************************************	For Options Level 3 Save 
if @Level3ID > 0 
	Begin
	If @AppPersonsRecordID > 0
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = APC.Volume, 
					@COptionsLevelsID = APLC.OptionsLevelsID
				FROM	AppPersonCoverage APC
					INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
				WHERE	APC.AppPersonRecordID = @AppPersonsRecordID AND APC.PersonsCoverageID = @PersonsCoverageID
					AND APLC.LevelFlag = 3
				End
			Else	-- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
	Else
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = PC.Volume,  
					@COptionsLevelsID = PLC.OptionsLevelsID
				FROM	PersonCoverage PC
					INNER JOIN PersonsLevelCoverage PLC ON PLC.PersonsCoverageID = PC.PersonsCoverageID
				WHERE	PC.PersonsCoverageID = @PersonsCoverageID
					AND PLC.LevelFlag = 3
				End
			Else -- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
--select '31.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	OptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 3
--select '32.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		if @NewHireFlag = 1
			Set @COptionsLevelsID = @Level1ID
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
			If @Level3ID > @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
			If @Level3ID < @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else -- both increase and decrease requires EOI
			Begin
			If @Level3ID <> @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		End
	Else -- cov amt level
		Begin
		If @NewHireFlag = 1 -- New Hire, consider NewHireEOIPermitted Amount
			SET @EOIPermittedAmount = @NewHireEOIPermittedAmount

		If @EOIAmountFlag = 0
			Begin
			SET @NewLevelVolume = @LevelVolume		
			End
		Else if @EOIAmountFlag = 1 -- GI Permitted, any thing greater req EOI
			Begin
--			select @EOILevelFlag , @AppLevelFlag , @NewLevelVolume , @intCode 
	--		SELECT @CVolume,@EOIPermittedAmount
			If @CVolume >= @EOIPermittedAmount 
				Begin
--select '33.@LevelVolume:', @LevelVolume, '-@CVolume:', @CVolume, '-@EOIPermittedAmount:', @EOIPermittedAmount
				If @LevelVolume > @CVolume
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else if @CVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else	-- @CVolume = @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
--select '34.@LevelVolume:', @LevelVolume, '-@CVolume:', @CVolume, '-@EOIPermittedAmount:', @EOIPermittedAmount
			SET @NewLevelVolume = @LevelVolume
			If @LevelVolume > @CVolume + @EOIPermittedAmount
				Begin
				SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
				SET @EOILevelFlag = 1
				return
				End
			End

		End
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
	If @AppPersonsRecordID > 0
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = APC.Volume, 
					@COptionsLevelsID = APLC.OptionsLevelsID
				FROM	AppPersonCoverage APC
					INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
				WHERE	APC.AppPersonRecordID = @AppPersonsRecordID AND APC.PersonsCoverageID = @PersonsCoverageID
					AND APLC.LevelFlag = 4
				End
			Else	-- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
	Else
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = PC.Volume,  
					@COptionsLevelsID = PLC.OptionsLevelsID
				FROM	PersonCoverage PC
					INNER JOIN PersonsLevelCoverage PLC ON PLC.PersonsCoverageID = PC.PersonsCoverageID
				WHERE	PC.PersonsCoverageID = @PersonsCoverageID
					AND PLC.LevelFlag = 4
				End
			Else -- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
--select '21.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	OptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 4
--select '22.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		if @NewHireFlag = 1
			Set @COptionsLevelsID = @Level1ID
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '23.@Level2ID:', @Level2ID
			If @Level4ID > @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
--select '24.@Level2ID:', @Level2ID
			If @Level4ID < @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else -- both increase and decrease requires EOI
			Begin
			If @Level4ID <> @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		End
	Else -- cov amt level
		Begin
		If @NewHireFlag = 1 -- New Hire, consider NewHireEOIPermitted Amount
			SET @EOIPermittedAmount = @NewHireEOIPermittedAmount

		If @EOIAmountFlag = 0
			Begin
			SET @NewLevelVolume = @LevelVolume		
			End
		Else if @EOIAmountFlag = 1 -- GI Permitted, any thing greater req EOI
			Begin
			If @CVolume >= @EOIPermittedAmount 
				Begin
				If @LevelVolume > @CVolume
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else if @CVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else	-- @CVolume = @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
			If @LevelVolume > @CVolume + @EOIPermittedAmount
				Begin
				SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
				SET @EOILevelFlag = 1
				return
				End
			End

		End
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
	If @AppPersonsRecordID > 0
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = APC.Volume, 
					@COptionsLevelsID = APLC.OptionsLevelsID
				FROM	AppPersonCoverage APC
					INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
				WHERE	APC.AppPersonRecordID = @AppPersonsRecordID AND APC.PersonsCoverageID = @PersonsCoverageID
					AND APLC.LevelFlag = 5
				End
			Else	-- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
	Else
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = PC.Volume,  
					@COptionsLevelsID = PLC.OptionsLevelsID
				FROM	PersonCoverage PC
					INNER JOIN PersonsLevelCoverage PLC ON PLC.PersonsCoverageID = PC.PersonsCoverageID
				WHERE	PC.PersonsCoverageID = @PersonsCoverageID
					AND PLC.LevelFlag = 5
				End
			Else -- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
--select '21.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	OptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 5
--select '22.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		if @NewHireFlag = 1
			Set @COptionsLevelsID = @Level1ID
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '23.@Level2ID:', @Level2ID
			If @Level5ID > @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
--select '24.@Level2ID:', @Level2ID
			If @Level5ID < @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else -- both increase and decrease requires EOI
			Begin
			If @Level5ID <> @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		End
	Else -- cov amt level
		Begin
		If @NewHireFlag = 1 -- New Hire, consider NewHireEOIPermitted Amount
			SET @EOIPermittedAmount = @NewHireEOIPermittedAmount

		If @EOIAmountFlag = 0
			Begin
			SET @NewLevelVolume = @LevelVolume		
			End
		Else if @EOIAmountFlag = 1 -- GI Permitted, any thing greater req EOI
			Begin
			If @CVolume >= @EOIPermittedAmount 
				Begin
				If @LevelVolume > @CVolume
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else if @CVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else	-- @CVolume = @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
			If @LevelVolume > @CVolume + @EOIPermittedAmount
				Begin
				SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
				SET @EOILevelFlag = 1
				return
				End
			End

		End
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
	If @AppPersonsRecordID > 0
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = APC.Volume, 
					@COptionsLevelsID = APLC.OptionsLevelsID
				FROM	AppPersonCoverage APC
					INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
				WHERE	APC.AppPersonRecordID = @AppPersonsRecordID AND APC.PersonsCoverageID = @PersonsCoverageID
					AND APLC.LevelFlag = 6
				End
			Else	-- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
	Else
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = PC.Volume,  
					@COptionsLevelsID = PLC.OptionsLevelsID
				FROM	PersonCoverage PC
					INNER JOIN PersonsLevelCoverage PLC ON PLC.PersonsCoverageID = PC.PersonsCoverageID
				WHERE	PC.PersonsCoverageID = @PersonsCoverageID
					AND PLC.LevelFlag = 6
				End
			Else -- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
--select '21.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	OptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 6
--select '22.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		if @NewHireFlag = 1
			Set @COptionsLevelsID = @Level1ID
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '23.@Level2ID:', @Level2ID
			If @Level6ID > @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
--select '24.@Level2ID:', @Level2ID
			If @Level6ID < @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else -- both increase and decrease requires EOI
			Begin
			If @Level6ID <> @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		End
	Else -- cov amt level
		Begin
		If @NewHireFlag = 1 -- New Hire, consider NewHireEOIPermitted Amount
			SET @EOIPermittedAmount = @NewHireEOIPermittedAmount

		If @EOIAmountFlag = 0
			Begin
			SET @NewLevelVolume = @LevelVolume		
			End
		Else if @EOIAmountFlag = 1 -- GI Permitted, any thing greater req EOI
			Begin
			If @CVolume >= @EOIPermittedAmount 
				Begin
				If @LevelVolume > @CVolume
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else if @CVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else	-- @CVolume = @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
			If @LevelVolume > @CVolume + @EOIPermittedAmount
				Begin
				SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
				SET @EOILevelFlag = 1
				return
				End
			End

		End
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
	If @AppPersonsRecordID > 0
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = APC.Volume, 
					@COptionsLevelsID = APLC.OptionsLevelsID
				FROM	AppPersonCoverage APC
					INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
				WHERE	APC.AppPersonRecordID = @AppPersonsRecordID AND APC.PersonsCoverageID = @PersonsCoverageID
					AND APLC.LevelFlag = 7
				End
			Else	-- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
	Else
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = PC.Volume,  
					@COptionsLevelsID = PLC.OptionsLevelsID
				FROM	PersonCoverage PC
					INNER JOIN PersonsLevelCoverage PLC ON PLC.PersonsCoverageID = PC.PersonsCoverageID
				WHERE	PC.PersonsCoverageID = @PersonsCoverageID
					AND PLC.LevelFlag = 7
				End
			Else -- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
--select '21.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	OptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 7
--select '22.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		if @NewHireFlag = 1
			Set @COptionsLevelsID = @Level1ID

		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '23.@Level2ID:', @Level2ID
			If @Level7ID > @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
--select '24.@Level2ID:', @Level2ID
			If @Level7ID < @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else -- both increase and decrease requires EOI
			Begin
			If @Level7ID <> @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		End
	Else -- cov amt level
		Begin
		If @NewHireFlag = 1 -- New Hire, consider NewHireEOIPermitted Amount
			SET @EOIPermittedAmount = @NewHireEOIPermittedAmount

		If @EOIAmountFlag = 0
			Begin
			SET @NewLevelVolume = @LevelVolume		
			End
		Else if @EOIAmountFlag = 1 -- GI Permitted, any thing greater req EOI
			Begin
			If @CVolume >= @EOIPermittedAmount 
				Begin
				If @LevelVolume > @CVolume
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else if @CVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else	-- @CVolume = @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
			If @LevelVolume > @CVolume + @EOIPermittedAmount
				Begin
				SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
				SET @EOILevelFlag = 1
				return
				End
			End

		End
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
	If @AppPersonsRecordID > 0
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = APC.Volume, 
					@COptionsLevelsID = APLC.OptionsLevelsID
				FROM	AppPersonCoverage APC
					INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
				WHERE	APC.AppPersonRecordID = @AppPersonsRecordID AND APC.PersonsCoverageID = @PersonsCoverageID
					AND APLC.LevelFlag = 8
				End
			Else	-- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
	Else
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = PC.Volume,  
					@COptionsLevelsID = PLC.OptionsLevelsID
				FROM	PersonCoverage PC
					INNER JOIN PersonsLevelCoverage PLC ON PLC.PersonsCoverageID = PC.PersonsCoverageID
				WHERE	PC.PersonsCoverageID = @PersonsCoverageID
					AND PLC.LevelFlag = 8
				End
			Else -- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
--select '21.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	OptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 8
--select '22.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		if @NewHireFlag = 1
			Set @COptionsLevelsID = @Level1ID
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '23.@Level2ID:', @Level2ID
			If @Level8ID > @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
--select '24.@Level2ID:', @Level2ID
			If @Level8ID < @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else -- both increase and decrease requires EOI
			Begin
			If @Level8ID <> @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		End
	Else -- cov amt level
		Begin
		If @NewHireFlag = 1 -- New Hire, consider NewHireEOIPermitted Amount
			SET @EOIPermittedAmount = @NewHireEOIPermittedAmount

		If @EOIAmountFlag = 0
			Begin
			SET @NewLevelVolume = @LevelVolume		
			End
		Else if @EOIAmountFlag = 1 -- GI Permitted, any thing greater req EOI
			Begin
			If @CVolume >= @EOIPermittedAmount 
				Begin
				If @LevelVolume > @CVolume
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else if @CVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else	-- @CVolume = @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
			If @LevelVolume > @CVolume + @EOIPermittedAmount
				Begin
				SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
				SET @EOILevelFlag = 1
				return
				End
			End

		End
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
	If @AppPersonsRecordID > 0
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = APC.Volume, 
					@COptionsLevelsID = APLC.OptionsLevelsID
				FROM	AppPersonCoverage APC
					INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
				WHERE	APC.AppPersonRecordID = @AppPersonsRecordID AND APC.PersonsCoverageID = @PersonsCoverageID
					AND APLC.LevelFlag = 9
				End
			Else	-- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
	Else
		Begin
			If @CYOptoutFlag = 0 
				Begin
				SELECT 	@CVolume = PC.Volume,  
					@COptionsLevelsID = PLC.OptionsLevelsID
				FROM	PersonCoverage PC
					INNER JOIN PersonsLevelCoverage PLC ON PLC.PersonsCoverageID = PC.PersonsCoverageID
				WHERE	PC.PersonsCoverageID = @PersonsCoverageID
					AND PLC.LevelFlag = 9
				End
			Else -- cy is optout
				Begin
				SELECT @CVolume = 0, @COptionsLevelsID = 0
				End
		End
--select '21.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	OptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 9
--select '22.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		if @NewHireFlag = 1
			Set @COptionsLevelsID = @Level1ID
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '23.@Level2ID:', @Level2ID
			If @Level9ID > @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
--select '24.@Level2ID:', @Level2ID
			If @Level9ID < @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		Else -- both increase and decrease requires EOI
			Begin
			If @Level9ID <> @COptionsLevelsID
				Begin
				Set @EOILevelFlag = 1
				SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
				return
				End
			End
		End
	Else -- cov amt level
		Begin
		If @NewHireFlag = 1 -- New Hire, consider NewHireEOIPermitted Amount
			SET @EOIPermittedAmount = @NewHireEOIPermittedAmount

		If @EOIAmountFlag = 0
			Begin
			SET @NewLevelVolume = @LevelVolume		
			End
		Else if @EOIAmountFlag = 1 -- GI Permitted, any thing greater req EOI
			Begin
			If @CVolume >= @EOIPermittedAmount 
				Begin
				If @LevelVolume > @CVolume
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else if @CVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			Else	-- @CVolume = @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @EOIPermittedAmount
					SET @AppLevelFlag = 0 -- new cov amt level causing eoi, current is greater than permitted, so no app record
					return
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
			If @LevelVolume > @CVolume + @EOIPermittedAmount
				Begin
				SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
				SET @EOILevelFlag = 1
				return
				End
			End

		End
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
