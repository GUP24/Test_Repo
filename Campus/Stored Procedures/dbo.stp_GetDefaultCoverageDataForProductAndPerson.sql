
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetDefaultCoverageDataForProductAndPerson]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetDefaultCoverageDataForProductAndPerson]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_GetDefaultCoverageDataForProductAndPerson
(
@PersonsID int, @EmployersID int, @ProductsID int, @CYNYFlag int, @DefOptionsID int OUTPUT,  @DefCovLvlsID int OUTPUT, @DefCovAmount decimal OUTPUT
)

AS

/********************************************************************************
FOR:		Returning Eligible Defaults for the person
CAMPUS VERSION: [5.0]
DATE CREATED:	[2/12/2003]
AUTHOR: 	[Subhash]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
3/16/2005	Subhash		Calculated volume is returned for Salary Multiple & Flat amount based volume type products

********************************************************************************/

SET NOCOUNT ON

Declare @DefaultOptionID int, @DefaultCoverageID int, @DefaultCovAmount int, @OptionEligible int, @IsOptnSalRngEligable int , @ThisYear int
Declare @eeProductTypeID int, @RoundVolRuleID int, @OptoutFlag int, @SalMultiple decimal(18,2), @FlatAmount decimal(18,2), @CurrentSalary decimal(18,2),
	@dtToDate varchar(10), @dtFromDate varchar(10)

SET @CurrentSalary = -1

If @CYNYFlag = 0
	begin
	set @ThisYear = 1
	Declare DefOptns insensitive Cursor for 
		SELECT 	DPC.DefaultOptionsID, DPC.DefaultCoverageLevelsID, DPC.DefaultCoverageAmount, P.eeProductTypeID, P.RoundingVolumeRuleID, 
			O.OptoutFlag, O.SalaryMultiple, O.FlatAmount 
		FROM	DefaultProductCoverage DPC 
			INNER JOIN Products P ON P.ProductsID = DPC.ProductsID
			INNER JOIN Options O ON O.OptionsID = DPC.DefaultOptionsID
		WHERE	DPC.ProductsID = @ProductsID AND DPC.EmployersID = @EmployersID
		Order by DPC.DefaultOptionsID, DPC.ProcessOrder 
	Open DefOptns 
	end

Else
	begin
	set @ThisYear = 2
	Declare DefOptns insensitive Cursor for 
		SELECT 	DPC.DefaultOptionsID, DPC.DefaultCoverageLevelsID, DPC.DefaultCoverageAmount, P.eeProductTypeID, P.RoundingVolumeRuleID, 
			O.OptoutFlag, O.SalaryMultiple, O.FlatAmount  
		FROM	NextYearDefaultProductCoverage DPC 
			INNER JOIN NextYearProducts P ON P.ProductsID = DPC.ProductsID
			INNER JOIN NextYearOptions O ON O.OptionsID = DPC.DefaultOptionsID
		WHERE	DPC.ProductsID = @ProductsID AND DPC.EmployersID = @EmployersID 
		Order by DPC.DefaultOptionsID, DPC.ProcessOrder 
	Open DefOptns 
	end

fetch next from DefOptns into @DefaultOptionID, @DefaultCoverageID, @DefaultCovAmount, @eeProductTypeID, @RoundVolRuleID, 
				@OptoutFlag, @SalMultiple, @FlatAmount 
WHILE (@@fetch_Status = 0)
	BEGIN
	--dbo.stp_CheckOptionEligible @OptionsID int, @PersonsID int, @EmployersID int, @CYNYFlag int, @OptionEligible int OUTPUT
	exec stp_CheckOptionEligible @DefaultOptionID, @PersonsID, @EmployersID, @CYNYFlag, @OptionEligible OUTPUT

	--select 'OptionEligible:', @OptionEligible

	set @IsOptnSalRngEligable = 0 
	If @OptionEligible = 1 
		begin 
		-- exec stp_CheckOptionSalaryRangeEligable (@EmpID, @PersID, @ProdID, @OptnID, @ThisYear = 1, @IsEligable output 
		exec stp_CheckOptionSalaryRangeEligable @EmployersID, @PersonsID, @ProductsID, @DefaultOptionID, @ThisYear, @IsOptnSalRngEligable OUTPUT 

		--select 'IsOptnSalaryRangeEligable:', @IsOptnSalRngEligable 

		If (@IsOptnSalRngEligable = 1) 
			begin 
				set @DefOptionsID = @DefaultOptionID 
				set @DefaultCoverageID = @DefaultCoverageID 
				set @DefaultCovAmount = @DefaultCovAmount 
				If @DefOptionsID is NULL
					Set @DefOptionsID = 0
				If @DefaultCoverageID is NULL
					Set @DefaultCoverageID = 0
				If @DefaultCovAmount is NULL
					Set @DefaultCovAmount = 0

				If (@eeProductTypeID = 3 OR @eeProductTypeID = 4) And @OptoutFlag = 0
					Begin
						If @SalMultiple > 0
							begin
								If @CurrentSalary = -1
									Begin
										Create table #tblCurrentSalary(OldSalary decimal(18,2), NewSalary decimal(18,2), CurrentSalary decimal(18,2), SalaryDiff decimal(18,2))
										set @dtToDate = convert(varchar(10),getdate(),101)
										set @dtFromDate = convert(varchar(10),getdate(),101)
										
										Insert Into #tblCurrentSalary (OldSalary, NewSalary, CurrentSalary, SalaryDiff)
											exec stp_S_PersonSalaryChanges @dtFromDate, @dtToDate, @PersonsID, @ProductsID, @CYNYFlag, 1

										Select @CurrentSalary = CurrentSalary from #tblCurrentSalary
										drop table #tblCurrentSalary
									end
								
								Set @DefaultCovAmount = @SalMultiple * @CurrentSalary
								If @RoundVolRuleID > 0
									exec Stp_RoundingValue @DefaultCovAmount,@RoundVolRuleID,@DefaultCovAmount output

							end
						else
							begin
								Set @DefaultCovAmount = @FlatAmount
								If @RoundVolRuleID > 0
									exec Stp_RoundingValue @DefaultCovAmount,@RoundVolRuleID,@DefaultCovAmount output
							end
					End
				
				Set @DefOptionsID = @DefOptionsID
				Set @DefCovLvlsID = @DefaultCoverageID
				Set @DefCovAmount = @DefaultCovAmount

				deallocate DefOptns 
				return 
			end 
		end 
	fetch next from DefOptns into @DefaultOptionID, @DefaultCoverageID, @DefaultCovAmount, @eeProductTypeID, @RoundVolRuleID, 
					@OptoutFlag, @SalMultiple, @FlatAmount
	END

deallocate DefOptns

-- When no record exists in the table
If @DefOptionsID is NULL
	Set @DefOptionsID = 0
If @DefaultCoverageID is NULL
	Set @DefaultCoverageID = 0
If @DefaultCovAmount is NULL
	Set @DefaultCovAmount = 0
Set @DefOptionsID = @DefOptionsID
Set @DefCovLvlsID = @DefaultCoverageID
Set @DefCovAmount = @DefaultCovAmount

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

