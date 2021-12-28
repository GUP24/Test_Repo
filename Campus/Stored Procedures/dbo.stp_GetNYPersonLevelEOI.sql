
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetNYPersonLevelEOI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetNYPersonLevelEOI]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_GetNYPersonLevelEOI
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
FOR:		[To find NY EOI requirement for coverage level record]
CAMPUS VERSION: [5.5]
DATE CREATED:	[2/26/2004]
AUTHOR: 	[Sdarisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
5/24/2004	yogesh		evaluating NewhIre for  NY
********************************************************************************/

Declare @Level1ID int, @Level2ID int, @Level3ID int, @Level4ID int, @Level5ID int, @Level6ID int, @Level7ID int, @Level8ID int, @Level9ID int
Declare @CVolume decimal(18,2), @COptionsLevelsID int, @HireDate smalldatetime, @today smalldatetime, @GracePeriod int, @NewHireFlag int, 
	@CYOptoutFlag int, @NbOFLevel int, @LevelTypeFlag int, @EOIProcessFlag int, @EOIAmountFlag int, @EOIPermittedAmount decimal(18,2), 
	@NewHireEOIPermittedAmount decimal(18,2), @SaveVolume int, @AuditLogonID int, @FOptionsLevelsID int, @FVolume decimal(18,2)

Declare @NYVolume decimal(18,2), @NYOptionsLevelsID int, @NYOptoutFlag int, @NYOptionsID int,@ProductPlanStartDate smalldatetime

SET	@EOILevelFlag = 0
SET	@AppLevelFlag = 0 -- For NY Approved rec
SET	@NewLevelVolume = 0
SET	@intCode = 0
SET	@NewHireFlag = 0
SET	@NYOptoutFlag = 1 
SET	@CYOptoutFlag = 1

Select @Level1ID =0, @Level2ID =0, @Level3ID =0, @Level4ID =0, @Level5ID =0, @Level6ID =0, @Level7ID =0, @Level8ID =0, @Level9ID =0

exec dbo.stp_ParseStringForOptionLevel @LevelString , @Level1ID output, @Level2ID output, @Level3ID output, 
@Level4ID output, @Level5ID output, @Level6ID output, @Level7ID output, @Level8ID output, @Level9ID output

SET	@today = convert(varchar, getdate(), 101)

Select @ProductPlanStartDate = productPlanSTartDate from NextYearproducts where productsid = @ProductsID
-- New Hire Information
SELECT	@HireDate = HireDate
FROM	Persons
WHERE	PERSONSID = @PersonsID

SELECT	@GracePeriod = GracePeriod
FROM	EmployersEvents
WHERE	EmployersID = @EmployersID AND eeEventsID = 1

If datediff(dd, dateadd(dd,@GracePeriod, @HireDate), @ProductPlanStartDate) < 0
	SET @NewHireFlag = 1
-- End of New Hire Information

-- Get CY and NY Optout information
If @CYOptionsID IS NOT NULL 
	Begin
	SELECT 	@CYOptoutFlag = OptoutFlag
	FROM	Options
	WHERE	OptionsID = @CYOptionsID
	End

If @CYOptoutFlag = 1 OR @CYOptionsID IS NULL -- cy optout or no record
	Begin
	SET @CYOptionsID = 0
	SET @CVolume = 0
	SET @COptionsLevelsID = 0
	End

If Exists(Select * from NextYearPersonCoverage Where PersonsID = @PersonsID And ProductsID = @ProductsID And OptionsID = @OptionsID)
	Begin
	SET @NYOptionsID = @OptionsID
	SELECT 	@NYOptoutFlag = OptoutFlag
	FROM	NextYearOptions
	WHERE	OptionsID = @NYOptionsID
	End

If @NYOptoutFlag = 1 -- ny is optout
	Begin
	SET @NYOptionsID = 0
	SET @NYVolume = 0
	SET @NYOptionsLevelsID = 0
	End
-- End of Get CY and NY Optout information

Select @NbOFLevel = CreditCostFlag from NextYearOptions where OptionsID = @OptionsID and EmployersID = @EmployersID 

If LEN(@LevelString) > 0
Begin
--**************************************For Options Level 1
if @Level1ID > 0 
	Begin
/*	If @NYOptionsID > 0
		Begin
		If @NYOptoutFlag = 0 
			Begin
			SELECT 	@NYVolume = NYPC.Volume,  
				@NYOptionsLevelsID = NYPLC.OptionsLevelsID
			FROM	NextYearPersonCoverage NYPC
				INNER JOIN NextYearPersonsLevelCoverage NYPLC ON NYPLC.PersonsCoverageID = NYPC.PersonsCoverageID
			WHERE	NYPC.PersonsID = @PersonsID AND NYPC.ProductsID = @ProductsID 
				AND NYPLC.LevelFlag = 1
			End
		End*/	
	If @AppPersonsRecordID > 0
		Begin
		If @CYOptoutFlag = 0 
			Begin
			SELECT 	@CVolume = APC.Volume, 
				@COptionsLevelsID = APLC.OptionsLevelsID
			FROM	AppPersonCoverage APC
				INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
			WHERE	APC.AppPersonRecordID = @AppPersonsRecordID
				AND APLC.LevelFlag = 1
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
			WHERE	PC.PersonsID = @PersonsID AND PC.ProductsID = @ProductsID 
				AND PLC.LevelFlag = 1
			End
		End

--select '1.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	NextYearOptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 1
--select '2.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '3.@Level1ID:', @Level1ID, '-@COptionsLevelsID:', @COptionsLevelsID
/*			If @Level1ID > @NYOptionsLevelsID
				Begin*/
				If @Level1ID > @COptionsLevelsID
					Begin
					Set @EOILevelFlag = 1
					SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
					return
					End
/*				End*/
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
/*			If @Level1ID < @NYOptionsLevelsID
				Begin*/
				If @Level1ID < @COptionsLevelsID
					Begin
					Set @EOILevelFlag = 1
					SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
					return
					End
/*				End*/
			End
		Else -- both increase and decrease requires EOI
			Begin
/*			If @Level1ID <> @NYOptionsLevelsID
				Begin*/
				If @Level1ID <> @COptionsLevelsID
					Begin
					Set @EOILevelFlag = 1
					SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
					return
					End
/*				End*/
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
/*			If @NYVolume >= @EOIPermittedAmount 
				Begin*/
				If @LevelVolume > @EOIPermittedAmount
					Begin
					If @LevelVolume > @CVolume
						Begin
						SET @EOILevelFlag = 1
						SET @NewLevelVolume = @CVolume
						SET @AppLevelFlag = 1 -- new cov amt level causing eoi, current approved is permitted, so app record
						return
						End
					Else
						Begin
						SET @NewLevelVolume = @LevelVolume
						End
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
/*				End*/
/*			Else if @NYVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					If @LevelVolume > @CVolume
						Begin
						SET @EOILevelFlag = 1
						SET @NewLevelVolume = @CVolume
						SET @AppLevelFlag = 1 -- new cov amt level causing eoi, current approved is permitted, so app record
						return
						End
					Else
						Begin
						SET @NewLevelVolume = @LevelVolume
						End
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End*/
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
/*			If @LevelVolume > @NYVolume + @EOIPermittedAmount
				Begin*/
				If @LevelVolume > @CVolume + @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
					SET @AppLevelFlag = 1 -- new cov amt level causing eoi, current approved is permitted, so app record
					return
					End
/*				End*/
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


--***************************************************	For Options Level 2
if @Level2ID > 0 
	Begin
/*	If @NYOptionsID > 0
		Begin
		If @NYOptoutFlag = 0 
			Begin
			SELECT 	@NYVolume = NYPC.Volume,  
				@NYOptionsLevelsID = NYPLC.OptionsLevelsID
			FROM	NextYearPersonCoverage NYPC
				INNER JOIN NextYearPersonsLevelCoverage NYPLC ON NYPLC.PersonsCoverageID = NYPC.PersonsCoverageID
			WHERE	NYPC.PersonsID = @PersonsID AND NYPC.ProductsID = @ProductsID 
				AND NYPLC.LevelFlag = 2
			End
		End*/
	If @AppPersonsRecordID > 0
		Begin
		If @CYOptoutFlag = 0 
			Begin
			SELECT 	@CVolume = APC.Volume, 
				@COptionsLevelsID = APLC.OptionsLevelsID
			FROM	AppPersonCoverage APC
				INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
			WHERE	APC.AppPersonRecordID = @AppPersonsRecordID
				AND APLC.LevelFlag = 2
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
			WHERE	PC.PersonsID = @PersonsID AND PC.ProductsID = @ProductsID 
				AND PLC.LevelFlag = 2
			End
		End

--select '1.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	NextYearOptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 2
--select '2.@LevelTypeFlag:', @LevelTypeFlag, '-@Level2ID:', @Level2ID, '-@COptionsLevelsID:', @COptionsLevelsID
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '3.@Level2ID:', @Level2ID, '-@COptionsLevelsID:', @COptionsLevelsID
/*			If @Level2ID > @NYOptionsLevelsID
				Begin*/
				If @Level2ID > @COptionsLevelsID
					Begin
					Set @EOILevelFlag = 1
					SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
					return
					End
/*				End*/
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
/*			If @Level2ID < @NYOptionsLevelsID
				Begin*/
				If @Level2ID < @COptionsLevelsID
					Begin
					Set @EOILevelFlag = 1
					SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
					return
					End
/*				End*/
			End
		Else -- both increase and decrease requires EOI
			Begin
/*			If @Level2ID <> @NYOptionsLevelsID
				Begin*/
				If @Level2ID <> @COptionsLevelsID
					Begin
					Set @EOILevelFlag = 1
					SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
					return
					End
/*				End*/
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
/*			If @NYVolume >= @EOIPermittedAmount 
				Begin*/
				If @LevelVolume > @EOIPermittedAmount
					Begin
					If @LevelVolume > @CVolume
						Begin
						SET @EOILevelFlag = 1
						SET @NewLevelVolume = @CVolume
						SET @AppLevelFlag = 1 -- new cov amt level causing eoi, current approved is permitted, so app record
						return
						End
					Else
						Begin
						SET @NewLevelVolume = @LevelVolume
						End
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
/*				End*/
/*			Else if @NYVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					If @LevelVolume > @CVolume
						Begin
						SET @EOILevelFlag = 1
						SET @NewLevelVolume = @CVolume
						SET @AppLevelFlag = 1 -- new cov amt level causing eoi, current approved is permitted, so app record
						return
						End
					Else
						Begin
						SET @NewLevelVolume = @LevelVolume
						End
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End*/
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
/*			If @LevelVolume > @NYVolume + @EOIPermittedAmount
				Begin*/
				If @LevelVolume > @CVolume + @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
					SET @AppLevelFlag = 1 -- new cov amt level causing eoi, current approved is permitted, so app record
					return
					End
/*				End*/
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

--***************************************************	For Options Level 3
if @Level3ID > 0 
	Begin
/*	If @NYOptionsID > 0
		Begin
		If @NYOptoutFlag = 0 
			Begin
			SELECT 	@NYVolume = NYPC.Volume,  
				@NYOptionsLevelsID = NYPLC.OptionsLevelsID
			FROM	NextYearPersonCoverage NYPC
				INNER JOIN NextYearPersonsLevelCoverage NYPLC ON NYPLC.PersonsCoverageID = NYPC.PersonsCoverageID
			WHERE	NYPC.PersonsID = @PersonsID AND NYPC.ProductsID = @ProductsID 
				AND NYPLC.LevelFlag = 3
			End
		End*/
	If @AppPersonsRecordID > 0
		Begin
		If @CYOptoutFlag = 0 
			Begin
			SELECT 	@CVolume = APC.Volume, 
				@COptionsLevelsID = APLC.OptionsLevelsID
			FROM	AppPersonCoverage APC
				INNER JOIN AppPersonsLevelCoverage APLC ON APLC.AppPersonCoverageID = APC.AppPersonRecordID
			WHERE	APC.AppPersonRecordID = @AppPersonsRecordID
				AND APLC.LevelFlag = 3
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
			WHERE	PC.PersonsID = @PersonsID AND PC.ProductsID = @ProductsID 
				AND PLC.LevelFlag = 3
			End
		End

--select '1.@COptionsLevelsID:', @COptionsLevelsID
	-- Check for Level support volume or coverage amount or not
	SELECT 	@LevelTypeFlag = LevelTypeFlag, 
		@EOIProcessFlag = EOIProcessFlag, 
		@EOIAmountFlag = EOIAmountFlag, 
		@EOIPermittedAmount = EOIPermittedAmount, 
		@NewHireEOIPermittedAmount = NewHireEOIPermittedAmount
	FROM	NextYearOptionsLevelsText 
	WHERE 	OptionsID = @OptionsID AND ProductsID = @ProductsID AND EmployersID = @EmployersID 
		AND LevelFlag = 3
--select '2.@LevelTypeFlag:', @LevelTypeFlag
	If @LevelTypeFlag = 0 -- non cov amt level
		Begin
		Set @NewLevelVolume = @LevelVolume
		If @EOIProcessFlag = 0
			Begin
			Set @EOILevelFlag = 0
			End
		Else If @EOIProcessFlag = 1 -- increase requires EOI
			Begin
--select '3.@Level3ID:', @Level3ID, '-@COptionsLevelsID:', @COptionsLevelsID
/*			If @Level3ID > @NYOptionsLevelsID
				Begin*/
				If @Level3ID > @COptionsLevelsID
					Begin
					Set @EOILevelFlag = 1
					SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
					return
					End
/*				End*/
			End
		Else If @EOIProcessFlag = 2 -- decrease requires EOI
			Begin
/*			If @Level3ID < @NYOptionsLevelsID
				Begin*/
				If @Level3ID < @COptionsLevelsID
					Begin
					Set @EOILevelFlag = 1
					SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
					return
					End
/*				End*/
			End
		Else -- both increase and decrease requires EOI
			Begin
/*			If @Level3ID <> @NYOptionsLevelsID
				Begin*/
				If @Level3ID <> @COptionsLevelsID
					Begin
					Set @EOILevelFlag = 1
					SET @AppLevelFlag = 0 -- non cov amt level causing eoi, so no app record
					return
					End
/*				End*/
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
/*			If @NYVolume >= @EOIPermittedAmount 
				Begin*/
				If @LevelVolume > @EOIPermittedAmount
					Begin
					If @LevelVolume > @CVolume
						Begin
						SET @EOILevelFlag = 1
						SET @NewLevelVolume = @CVolume
						SET @AppLevelFlag = 1 -- new cov amt level causing eoi, current approved is permitted, so app record
						return
						End
					Else
						Begin
						SET @NewLevelVolume = @LevelVolume
						End
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
/*				End*/
/*			Else if @NYVolume < @EOIPermittedAmount
				Begin
				If @LevelVolume > @EOIPermittedAmount
					Begin
					If @LevelVolume > @CVolume
						Begin
						SET @EOILevelFlag = 1
						SET @NewLevelVolume = @CVolume
						SET @AppLevelFlag = 1 -- new cov amt level causing eoi, current approved is permitted, so app record
						return
						End
					Else
						Begin
						SET @NewLevelVolume = @LevelVolume
						End
					End
				Else
					Begin
					SET @NewLevelVolume = @LevelVolume
					End
				End*/
			End
		Else -- a specific amount is permitted, with any increase amount greater requires EOI
			Begin
			SET @NewLevelVolume = @LevelVolume
/*			If @LevelVolume > @NYVolume + @EOIPermittedAmount
				Begin*/
				If @LevelVolume > @CVolume + @EOIPermittedAmount
					Begin
					SET @EOILevelFlag = 1
					SET @NewLevelVolume = @CVolume + @EOIPermittedAmount
					SET @AppLevelFlag = 1 -- new cov amt level causing eoi, current approved is permitted, so app record
					return
					End
/*				End*/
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


/*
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
		if (Select count(*) from AppPersonslevelCoverage where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID 
			and LevelFlag = 4 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update AppPersonslevelCoverage set OptionsLevelsID = @Level4ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID and 
			LevelFlag = 4 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into AppPersonslevelCoverage (PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @AppPersonsRecordID,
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
		if (Select count(*) from AppPersonslevelCoverage where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID 
			and LevelFlag = 5 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update AppPersonslevelCoverage set OptionsLevelsID = @Level5ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID and 
			LevelFlag = 5 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into AppPersonslevelCoverage (PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @AppPersonsRecordID,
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
		if (Select count(*) from AppPersonslevelCoverage where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID 
			and LevelFlag = 6 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update AppPersonslevelCoverage set OptionsLevelsID = @Level6ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID and 
			LevelFlag = 6 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into AppPersonslevelCoverage (PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @AppPersonsRecordID,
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
		if (Select count(*) from AppPersonslevelCoverage where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID 
			and LevelFlag = 7 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update AppPersonslevelCoverage set OptionsLevelsID = @Level7ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID and 
			LevelFlag = 7 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into AppPersonslevelCoverage (PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @AppPersonsRecordID,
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
		if (Select count(*) from AppPersonslevelCoverage where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID 
			and LevelFlag = 8 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update AppPersonslevelCoverage set OptionsLevelsID = @Level8ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID and 
			LevelFlag = 8 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into AppPersonslevelCoverage (PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @AppPersonsRecordID,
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
		if (Select count(*) from AppPersonslevelCoverage where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID 
			and LevelFlag = 9 and PersonsID = @PersonsID  and EmployersID = @EmployersID )> 0 
			Begin
			Update AppPersonslevelCoverage set OptionsLevelsID = @Level9ID, AuditLogonID = @AuditLogonID, LevelAmount = @SaveVolume
			where PersonsCoverageID = @PersonsCoverageID and AppPersonCoverageID = @AppPersonsRecordID and 
			LevelFlag = 9 and PersonsID = @PersonsID  and EmployersID = @EmployersID 
			End
		Else
			Begin
			Insert Into AppPersonslevelCoverage (PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, 
			OptionsLevelsID, LevelFlag, LevelAmount, AuditLogonID) Values ( @PersonsCoverageID, @AppPersonsRecordID,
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
*/
End




GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_GetNYPersonLevelEOI]  TO [eeCampus]
GO
