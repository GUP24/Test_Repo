SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_VerifyPersonCurrentEnrollment]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_VerifyPersonCurrentEnrollment]
GO

Create Procedure stp_VerifyPersonCurrentEnrollment
	@PersonsID int,
	@EffDate smalldatetime,
	@ProductsID int,
	@OptionsID int,
	@eeCoverageLevelsID int,
	@Volume decimal(18,4)  = 0,
	@LevelString varchar(50) = null,
	@ProcessFlag tinyint = 0, -- 0 CY, 1 NY
	@RetValue tinyint output,
	@PayCost decimal(18,4) output,
	@MonthlyCost decimal(18,4) output,
	@Premium decimal(18,4) output,
	@RatePer decimal(18,4) output,
	@Rate decimal(18,4) output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 7/20/2004
	Created By		: yogesh
	Description		: this procedure verifies the current enrollment of the ee for frozen cost purposes.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
declare 	@PersonsID int,
			@EventsID int,
			@EffDate smalldatetime,
			@ProductsID int,
			@OptionsID int,
			@eeCoverageLevelsID int,
			@Volume decimal(18,4) ,
			@LevelString varchar(50),
			@ProcessFlag tinyint, -- 0 CY, 1 NY
			@RetValue tinyint 

select 	@PersonsID = 117101,
		@EventsID  = 29,
		@EffDate  = '7/14/2004',
		@ProductsID  = 250,
		@OptionsID  = 1160,
		@eeCoverageLevelsID  = 1,
		@Volume  = 0,
		@LevelString = '',
		@ProcessFlag  = 0 

End Test Variable Definition **/

Declare @iLoopTableFlag tinyint, @i int,@j int
Declare @Level1ID int,@Level2ID int,@Level3ID int, @Level4ID int,@Level5ID int,@Level6ID int,@Level7ID int,@Level8ID int,@Level9ID int
Declare @LevelType tinyint,@LevelFlag tinyint,@OptionsLevelsID int,@CoverageAmount decimal(18,4)

Set @RetValue = 0 -- Not Current
Set @PayCost = 0
Set @MonthlyCost = 0
Set @Premium = 0
Set @RatePer  = 0
Set @Rate = 0

BEGIN
	SET NOCOUNT ON
	if exists (Select * from EventPersonCoverage Where PersonsID = @PersonsID and	ProductsID = @ProductsID)
		BEGIN
			Set @iLoopTableFlag = 1
			if exists (Select * from EventPersonCoverage epc INNER JOIN Products p ON  p.ProductsID  = epc.ProductsID 
							Where epc.PersonsID = @PersonsID and epc.ProductsID = @ProductsID and epc.OptionsID = @OptionsID and 
							isnull(eeCoverageLevelsID,0) = Case When (p.eeProductTypeID in (2,4)) Then @eeCoverageLevelsID Else 0 End and 
							isnull(Volume,0) = Case When (p.eeProductTypeID in (3,4,5,11)) Then @Volume Else 0 End)
				Set @RetValue = 1
			Else
				begin
					Set @RetValue = 0 -- the record does not match no further processing is required
					return
				end
		END
	Else
		BEGIN
			If exists (Select * from AppPersonCoverage Where PersonsID = @PersonsiD and ProductsID = @ProductsID and CoverageEndDate is Null and 
						eeApprovalFlagID = 1 and CoverageChangeDate between convert(varchar(10),getdate(),101) and @EffDate)
				BEGIN
					-- Check AppPersonCoverage
					Set @iLoopTableFlag = 1
					if exists (Select * from EventPersonCoverage epc INNER JOIN Products p ON  p.ProductsID  = epc.ProductsID 
									Where epc.PersonsID = @PersonsID and epc.ProductsID = @ProductsID and epc.OptionsID = @OptionsID and 
									isnull(eeCoverageLevelsID,0) = Case When (p.eeProductTypeID in (2,4)) Then @eeCoverageLevelsID Else 0 End and 
									isnull(Volume,0) = Case When (p.eeProductTypeID in (3,4,5,11)) Then @Volume Else 0 End)
						Set @RetValue = 1
					Else
						begin
							Set @RetValue = 0 -- the record does not match no further processing is required
							return
						end
				END
			Else
				BEGIN
					-- Check PersonCoverage
					--Select 'Here'
					Set @iLoopTableFlag = 3
					if exists (Select * from PersonCoverage epc INNER JOIN Products p ON  p.ProductsID  = epc.ProductsID 
									Where epc.PersonsID = @PersonsID and epc.ProductsID = @ProductsID and epc.OptionsID = @OptionsID and 
									isnull(eeCoverageLevelsID,0) = Case When (p.eeProductTypeID in (2,4)) Then @eeCoverageLevelsID Else 0 End and 
									isnull(Volume,0) = Case When (p.eeProductTypeID in (3,4,5,11)) Then @Volume Else 0 End)
						Set @RetValue = 1
					Else
						begin
							Set @RetValue = 0 -- the record does not match no further processing is required
							return
						end
				END
		END

	if Exists (Select * from Products Where ProductsID = @ProductsID and eeProductTypeID = 11)  and len(@LevelString) > 0-- Multi Level Product Type
		BEGIN
			-- Need to Check the LevelCoverage Table Also
			Create Table #VerifyCurrentEnroll (LevelType tinyint,LevelFlag tinyint,OptionsLevelsID int,CoverageAmount decimal(18,4),ProcessOrder int identity(1,1))
			
			if @iLoopTableFlag = 1
				Insert into #VerifyCurrentEnroll (LevelType,LevelFlag,OptionsLevelsID,CoverageAmount)
					Select olt.LevelTypeFlag,epc.LevelFlag,epc.OptionsLevelsID,epc.LevelAmount
						from EventPersonsLevelCoverage epc 
							INNER JOIN OptionsLevels ol ON ol.OptionsLevelsID = epc.OptionsLevelsID 
							INNER JOIN OptionsLevelsText olt ON ol.OptionsID = olt.OptionsID and 
								olt.LevelFlag = ol.LevelFlag and ol.ProductsID = olt.ProductsID
					Where olt.productsid = @ProductsID and olt.optionsid = @OptionsID and epc.PersonsID = @PersonsID
			Else if @iLoopTableFlag = 2
				Insert into #VerifyCurrentEnroll (LevelType,LevelFlag,OptionsLevelsID,CoverageAmount)
					Select olt.LevelTypeFlag,epc.LevelFlag,epc.OptionsLevelsID,epc.LevelAmount
						from AppPersonsLevelCoverage epc 
							INNER JOIN OptionsLevels ol ON ol.OptionsLevelsID = epc.OptionsLevelsID 
							INNER JOIN OptionsLevelsText olt ON ol.OptionsID = olt.OptionsID and 
								olt.LevelFlag = ol.LevelFlag and ol.ProductsID = olt.ProductsID
					Where olt.productsid = @ProductsID and olt.optionsid = @OptionsID and epc.PersonsID = @PersonsID
			Else If @iLoopTableFlag = 3
				Insert into #VerifyCurrentEnroll (LevelType,LevelFlag,OptionsLevelsID,CoverageAmount)
					Select olt.LevelTypeFlag,epc.LevelFlag,epc.OptionsLevelsID,epc.LevelAmount
						from PersonsLevelCoverage epc 
							INNER JOIN OptionsLevels ol ON ol.OptionsLevelsID = epc.OptionsLevelsID 
							INNER JOIN OptionsLevelsText olt ON ol.OptionsID = olt.OptionsID and 
								olt.LevelFlag = ol.LevelFlag and ol.ProductsID = olt.ProductsID
					Where olt.productsid = @ProductsID and olt.optionsid = @OptionsID and epc.PersonsID = @PersonsID
			
			Select @i = count(*) from #VerifyCurrentEnroll
			Set @j = 1
			
			if @i > 0
				BEGIN
					Select @Level1ID =0, @Level2ID =0, @Level3ID =0, @Level4ID =0, @Level5ID =0, @Level6ID =0, @Level7ID =0, @Level8ID =0, @Level8ID =0
					exec dbo.stp_ParseStringForOptionLevel @LevelString , @Level1ID output, @Level2ID output, @Level3ID output, @Level4ID output, @Level5ID output,
					@Level6ID output, @Level7ID output, @Level8ID output, @Level9ID output

				
					While @j <= @i
						BEGIN
							Select @LevelType = LevelType,@LevelFlag = LevelFlag,@OptionsLevelsID = OptionsLevelsID,@CoverageAmount = CoverageAmount
								from #VerifyCurrentEnroll Where ProcessOrder = @j
							
							if (@LevelType = 0 and  @OptionsLevelsID != Case	@LevelFlag
																					When 1 then @Level1ID
																					When 2 then @Level2ID
																					When 3 then @Level3ID
																					When 4 then @Level4ID
																					When 5 then @Level5ID
																					When 6 then @Level6ID
																					When 7 then @Level7ID
																					When 8 then @Level8ID
																					When 9 then @Level9ID
																				End)
								BEGIN
									Set @RetValue = 0
									goto EndResult
								END
							Else if (@LevelType != 0  AND @Volume != @CoverageAmount)
								BEGIN
									Set @RetValue = 0
									goto EndResult
								END
							Else
								Set @RetValue = 1
								
							Set @j = @j + 1
						END
				END
EndResult:
			Drop Table #VerifyCurrentEnroll
		END
	if @RetValue = 1
		BEGIN
			if @iLoopTableFlag = 1
				Select @PayCost = Case TaxFlag When 1 then PayPeriodCostPre Else PayPeriodCostPost End,
					@MonthlyCost = Case TaxFlag When 1 then MonthlyCostPre Else MonthlyCostPost End,
					@Premium = MonthlyPremium,
					@Rate = Rate,
					@RatePer = RatePer
				from EventPersonCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID
			Else If @iLoopTableFlag = 2
				Select @PayCost = Case TaxFlag When 1 then PayPeriodCostPre Else PayPeriodCostPost End,
					@MonthlyCost = Case TaxFlag When 1 then MonthlyCostPre Else MonthlyCostPost End,
					@Premium = MonthlyPremium,
					@Rate = Rate,
					@RatePer = RatePer
				from AppPersonCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID
			Else if @iLoopTableFlag = 3
				Select @PayCost = Case TaxFlag When 1 then PayPeriodCostPre Else PayPeriodCostPost End,
					@MonthlyCost = Case TaxFlag When 1 then MonthlyCostPre Else MonthlyCostPost End,
					@Premium = MonthlyPremium,
					@Rate = Rate,
					@RatePer = RatePer
				from PersonCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID
		END
	--Select @RetValue		
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

