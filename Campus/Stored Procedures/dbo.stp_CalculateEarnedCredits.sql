SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_CalculateEarnedCredits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CalculateEarnedCredits]
GO

Create Procedure dbo.stp_CalculateEarnedCredits
	@CallID int,
	@NYFlag tinyint = 0,
	@CoverageID int = 0,
	@Credits decimal(18,4) output,
	@NewTotalCredits decimal(18,4) Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 2/9/2004
	Created By		: yogesh
	Description		: this procedure calculates the changes to the earned credits due to an election.

	Modification Date	:
	Modified By		:
	Description		:
	
**/

/** Test Variable Definition
Declare	@CallID int,
	@NYFlag tinyint ,
	@CoverageID int ,
	@Credits decimal(18,4) ,
	@NewTotalCredits decimal(18,4) ,
	@DiffinCredits decimal(18,4) 

Set @CallID = 0
Set @NYFlag = 0
Set @CoverageID = 74613

End Test Variable Definition **/

Declare @OldCredits decimal(18,4), @EmployersID int, @ProductsID int, @OptionsID int, @CoverageLevelsID int,
		@EffDate smalldatetime, @RecordID int, @TotalCredits decimal(18,4),@FormulaValuesID int,
		@PersonsID int, @FlexCreditRecordID int
BEGIN
	-- Based on Call ID Process record
	set nocount on
	if @NYFlag = 0 -- CY
		begin
			If @CallID in (0,1,4) -- APC approved effective record or Enrollment modification of benefit record or rebalance
				BEGIN
					Select @EmployersID = EmployersID, @ProductsID = ProductsID , @EffDate = CoverageChangeDate, 
					@OptionsID  = OptionsID, @CoverageLevelsID = isnull(eeCoverageLevelsID,0),
					@FlexCreditRecordID  = FlexCreditRecordID,
					@PersonsID = PersonsID from  AppPersonCoverage Where AppPersonRecordID = @CoverageID									

					if @FlexCreditRecordID is null
						set @FlexCreditRecordID = 0
					
					Select  top 1 @RecordID = apc.AppPersonRecordID from AppPersonCoverage apc INNER JOIN Products p ON p.ProductsID = apc.ProductsID Where
						p.eeProductTypeID = 12 and apc.eeApprovalFlagID = 1 and apc.EmployersID = @EmployersID and AppPersonRecordID != coalesce(@FlexCreditRecordID,AppPersonRecordID)
						and apc.PersonsID = @PersonsID	and apc.CoverageChangeDate <= @EffDate and convert(varchar(10),apc.CoverageChangeDate,101) >= convert(varchar(10),getdate(),101) 
						AND (CoverageEndDate is NULL OR apc.CoverageEndDate > getdate()) order by apc.CoverageChangeDate desc

--					select 'Call No', @CallID,@RecordID
					
					If @RecordID is NOT NULL and @RecordID > 0
						BEGIN
							--Select ' I am Here',@Credits
							Select @TotalCredits = isnull(GoalAmount,0) from AppPersonCoverage apc Where AppPersonRecordID = @RecordID
							
							if exists (Select  top 1 *  from AppPersonCoverage apc INNER JOIN Products p ON p.ProductsID = apc.ProductsID Where
								apc.eeApprovalFlagID = 1 and apc.EmployersID = @EmployersID and apc.ProductsID = @ProductsID and apc.AppPersonRecordID != @CoverageID 
								and apc.PersonsID = @PersonsID	and apc.CoverageChangeDate <= @EffDate and apc.CoverageChangeDate >= getdate()  and apc.CoverageEndDate is NULL
								order by apc.CoverageChangeDate desc)
									Select  top 1 @OldCredits =  isnull(apc.Credits,0)   from AppPersonCoverage apc INNER JOIN Products p ON p.ProductsID = apc.ProductsID Where
										apc.eeApprovalFlagID = 1 and apc.EmployersID = @EmployersID and apc.ProductsID = @ProductsID and apc.AppPersonRecordID != @CoverageID 
										and apc.PersonsID = @PersonsID	and apc.CoverageChangeDate < @EffDate and apc.CoverageChangeDate > getdate() and (apc.CoverageEndDate is NULL OR apc.CoverageEndDate > getdate())
										order by apc.CoverageChangeDate desc
							Else 
								Select @OldCredits =  isnull(Credits,0) from PersonCoverage Where ProductsID = @ProductsID and PersonsID = @PersonsID and EmployersID = @EmployersID AND (CoverageEndDate is NULL OR CoverageEndDate > getdate())
	
							if @CallID IN (1,4)
								BEGIN
--									select @ProductsID,@OptionsiD
									Exec stp_CostCalculation @ProductsID,@OptionsID,@CoverageLevelsID,@PersonsID,@EmployersID,@FormulaValuesID Output,''
									Select @Credits = Credits from FormulaValuesCosts Where FormulaValuesID = @FormulaValuesID
								END
							Else if @CallID = 0
								Select @Credits = Credits from AppPersonCoverage Where AppPersonRecordID = @CoverageID AND CoverageEndDate is NULL
						END
					Else
						BEGIN
									Select @TotalCredits = isnull(GoalAmount,0) from PersonCoverage pc INNER JOIN Products p ON p.productsID = pc.ProductsID
									Where PersonsiD = @PersonsID and PC.EmployersID = @EmployersID and p.eeProductTypeID = 12 and CoverageEndDate is NULL
						
									Select @OldCredits = isnull(Credits,0) from PersonCoverage Where productsID = @ProductsID and EmployersID = @EmployersID and 
									PersonsID = @PersonsID and (CoverageEndDate is NULL OR CoverageEndDate > getdate())
									
									if @CallID != 4									
										Select @Credits = Credits from AppPersonCoverage Where AppPersonRecordID = @CoverageID  AND (CoverageEndDate is NULL OR CoverageEndDate > getdate())
									Else
									BEGIN
										Exec stp_CostCalculation @ProductsID,@OptionsID,@CoverageLevelsID,@PersonsID,@EmployersID,@FormulaValuesID Output,''
										Select @Credits = Credits from FormulaValuesCosts Where FormulaValuesID = @FormulaValuesID
									END
						END

--					Select 'Here', @TotalCredits,@Credits,@OldCredits

					if @CallID != 4
						Set @NewTotalCredits = isnull(@TotalCredits,0) - isnull(@OldCredits,0) + isnull(@Credits,0)					
					Else
						Set @NewTotalCredits = isnull(@Credits,0)  - isnull(@OldCredits,0)

				END
			Else If @CallID in (2) -- 
				BEGIN
					Select @EmployersID = EmployersID, @ProductsID = ProductsID , @EffDate = CoverageChangeDate, 
					@OptionsID  = OptionsID, @CoverageLevelsID = isnull(eeCoverageLevelsID,0),
					@PersonsID = PersonsID from  PersonCoverage Where PersonsCoverageID = @CoverageID	

					Exec stp_CostCalculation @ProductsID,@OptionsID,@CoverageLevelsID,@PersonsID,@EmployersID,@FormulaValuesID Output,''
					Select @Credits = Credits from FormulaValuesCosts Where FormulaValuesID = @FormulaValuesID

					Set @NewTotalCredits = isnull(@Credits,0)
				END
/**		Enrollment Modification will not balance the credits	
		Else if @CallID = 3 -- PC Enrollment Modification of election
				BEGIN
					--select 'Call No', @CallID
					Set @OldCredits = isnull(@Credits,0)
					Select @EmployersID = EmployersID, @ProductsID = ProductsID , @EffDate = CoverageChangeDate, 
					@OptionsID  = OptionsID, @CoverageLevelsID = isnull(eeCoverageLevelsID,0),
					@PersonsID = PersonsID from  PersonCoverage Where PersonsCoverageID = @CoverageID AND CoverageEndDate is NULL									
				
					Exec stp_CostCalculation @ProductsID,@OptionsID,@CoverageLevelsID,@PersonsID,@EmployersID,@FormulaValuesID Output,''
					Select @Credits = isnull(Credits,0) from FormulaValuesCosts Where FormulaValuesID = @FormulaValuesID

					Select @TotalCredits = isnull(GoalAmount,0) from PersonCoverage pc INNER JOIN Products p ON p.ProductsID = pc.ProductsID
					where pc.EmployersID = @EmployersID and pc.PersonsID = @PersonsID and p.eeProductTypeID = 12 AND CoverageEndDate is NULL
					
					--Select 'Here', @TotalCredits,@Credits,@OldCredits
					Set @NewTotalCredits = isnull(@TotalCredits,0) - @OldCredits + @Credits
					Set @DiffinCredits = @Credits - @OldCredits
				END**/
		end
	Else If @NYFlag = 1
		BEGIN
			Select @EmployersID = EmployersID,@PersonsID  = PersonsID,@EffDate  = CoverageChangeDate,
			@CoverageLevelsID = isnull(eeCoverageLevelsID,0),@OptionsID = OptionsID,@ProductsID = ProductsID
			from NextYearPersonCoverage Where PersonsCoverageID = @CoverageID AND CoverageEndDate is NULL
			
			Exec stp_NextYearCostCalculation @ProductsID,@OptionsID,@CoverageLevelsID,@PersonsID,@EmployersID,@FormulaValuesID Output,''
			Select @Credits = Credits from NextYearFormulaValCosts Where FormulaValuesID = @FormulaValuesID

			Set @NewTotalCredits = isnull(@Credits,0)
		END
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
