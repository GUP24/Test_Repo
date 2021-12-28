
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		Reverse Dependecy Check for product based on volume and Options.
CAMPUS VERSION: 4.5
DATE CREATED:	01/12/2001
AUTHOR: 	Pradeep Kumar
DESCRIPTION	Will validate the selected coverage for Secondary product if any 
		change in Primary ptoduct. Used in Next Year Section.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	sdarisipudi	Procedure Encrypted
01/09/2003	Pradeep		Change float to decimal
08/05/2003    kbeke    ttweb 4812 - if 1st product breaks dependency, need to return
2/22/2005	subhash		Coverage Level eligibility is uncommented
********************************************************************************/

CREATE Procedure stage.Stp_CheckNYReverseDependencyProductEligibility
(
@EmployersID int,@PersonsID int ,@MainProductsID int  , @MainOptionsID int , 
@MainCovLevelID int, @MainVolume Decimal(18,2) , @EventID int, @bRevDepProductFlag int output, 
@ProductName varchar(100) output
)

as

Declare @WaitingRuleID int
Declare @EffDate smalldatetime
Declare @HireDate smalldatetime
Declare @NHEffDate smalldatetime
Declare @SecProductsID int
Declare @SecOptionsID int
Declare @SecPercentage Decimal(18,4)
Declare @PrimOptionsID int
Declare @DepProdFlag int

Declare @PendCount int
Declare @AppCount int
Declare @PCount int
Declare @OptCount1 int
Declare @OptCount2 int
Declare @OptCount3 int

Declare @SelOptionsID int
Declare @SelVolume Decimal(18,2)
Declare @SelCED smallDatetime
Declare @SelCovLevel int
Declare @Prodname varChar(100)
Declare @ReduceVol Decimal(18,2)
Declare @ClassID int
Declare @LastTerminationDate smalldatetime
Declare @IntDays int
Declare @NotReInstatementMaxDays int
Declare @ReInstatementMaxDays int
Declare @intERWRID int

Set nocount on


Set @SelOptionsID =0
Set @SelVolume = 0
Set @SelCovLevel = 0
Set @SelCED = null

Set @bRevDepProductFlag = 0  
Set @ProductName = ''
--select * from EmployersOptionWaitingRule where

Select @ClassID = eeClassID, @HireDate = HireDate,  @LastTerminationDate = LastTerminationDate from Persons where PersonsID = @PersonsID
Select @ReInstatementMaxDays = ReInstatementMaxDays , @NotReInstatementMaxDays = NotReInstatementMaxDays from Employers where EmployersID = @EmployersID
-- ************************************Calculate Coverage Effective Date
if @LastTerminationDate is null
	Begin
	set @WaitingRuleID = 0	
	Select @WaitingRuleID = EffectiveWaitingRuleID, @intERWRID = EmployerWaitingRuleID from EmployersWaitingRule Where employersid = @EmployersID   and Productid = @MainProductsID and eeEventID = 1 and RangeClassIDFrom <= @ClassID
		and RangeClassIDTo > = @ClassID

	Select @WaitingRuleID = isnull(EffectiveWaitingRuleID, @WaitingRuleID)
	from EmployersOptionWaitingRule
	Where OptionsID = @MainOptionsID
		AND EmployerWaitingRuleID = @intERWRID
		AND RangeClassIDFrom <= @ClassID
		AND RangeClassIDTo >= @ClassID
	exec stp_CalculateBeginandChangeDate @WaitingRuleID, @HireDate, @NHEffDate output
	End
else
	Begin
	set @intDays = datediff(day, @LastTerminationDate , @HireDate)
	if @intDays > @ReInstatementMaxDays and @intDays <= @NotReInstatementMaxDays
		Begin
		set @WaitingRuleID = 0	
		Select @WaitingRuleID = EffectiveWaitingRuleID from EmployersWaitingRule Where employersid = @EmployersID   and ProductID = @MainProductsID and eeEventID = 57 and RangeClassIDFrom <= @ClassID
			and RangeClassIDTo > = @ClassID

		Select @WaitingRuleID = isnull(EffectiveWaitingRuleID, @WaitingRuleID)
		from EmployersOptionWaitingRule
		Where OptionsID = @MainOptionsID
				AND EmployerWaitingRuleID = @intERWRID
				AND RangeClassIDFrom <= @ClassID
				AND RangeClassIDTo >= @ClassID
		exec stp_CalculateBeginandChangeDate @WaitingRuleID, @HireDate, @NHEffDate output
		End
	else if @intDays < @ReInstatementMaxDays 
		Set @NHEffDate = Getdate()
	Else if @intDays > @NotReInstatementMaxDays
		Begin
		set @WaitingRuleID = 0	
		Select @WaitingRuleID = EffectiveWaitingRuleID from EmployersWaitingRule Where employersid = @EmployersID   and ProductID = @MainProductsID and eeEventID = 1 and RangeClassIDFrom <= @ClassID
			and RangeClassIDTo > = @ClassID

		Select @WaitingRuleID = isnull(EffectiveWaitingRuleID, @WaitingRuleID)
		from EmployersOptionWaitingRule
		Where OptionsID = @MainOptionsID
				AND EmployerWaitingRuleID = @intERWRID
				AND RangeClassIDFrom <= @ClassID
				AND RangeClassIDTo >= @ClassID
		exec stp_CalculateBeginandChangeDate @WaitingRuleID, @HireDate, @NHEffDate output
		End
	End

Select @EffDate = ProductPlanStartDate from NextyearProducts where ProductsID = @MainProductsID

if dateDiff(day, @EffDate, @NHEffDate) > 0 
	set @EffDate = @NHEffDate
else
	set @EffDate = @EffDate
-- ******************** End Coverage Effective Date


Declare  DepProd cursor for
	Select PrimaryProductID, PrimaryOptionsID , DependencyOptionsID, DependencyPercentage from NextYearDependencyProducts where DependencyProductID = @MainProductsID and EmployersID = @EmployersID
open DepProd
Fetch next from DepProd into @SecProductsID, @SecOptionsID, @PrimOptionsID, @SecPercentage 
while @@Fetch_Status = 0
	Begin
		Select @PendCount = Count(*) from NextYearPendingPersCoverage where PersonsID = @PersonsID and ProductsID = @SecProductsID and EmployersID = @EmployersID 
		if @PendCount > 0 
			Begin 
				Select Top 1 @SelOptionsID = OptionsID , @SelVolume = Volume, @SelCovLevel = eeCoverageLevelsID, @SelCED = CoverageEnddate from 
						NextYearPendingPersCoverage where PersonsID = @PersonsID and ProductsID = @SecProductsID and EmployersID = @EmployersID 
						order by CoverageChangeDate Desc
			end
		else
			Begin
				Select @PCount = count(*) from NextYearPersonCoverage where PersonsID = @PersonsID and ProductsID = @SecProductsID and EmployersID = @EmployersID 	
				if @PCount > 0 
					Begin
						Select @SelOptionsID = OptionsID , @SelVolume = Volume , @SelCovLevel = eeCoverageLevelsID, @SelCED = CoverageEnddate from 
							NextYearPersonCoverage where PersonsID = @PersonsID and ProductsID = @SecProductsID and EmployersID = @EmployersID 
					end
			end
		Select @ProdName = ProductName from NextYearProducts where ProductsID = @SecProductsID and EmployersID = @EmployersID
		if @SelOptionsID > 0 
			Begin
				If @SelCED is null or @SelCED > @EffDate
					Begin
						--Select @SelOptionsID , @SecProductsID ,@EmployersID
						Select @DepProdFlag = DependencyProductFlag from NextYearOptions where OptionsID = @SelOptionsID and ProductsID = @SecProductsID and EmployersID = @EmployersID
						if @DepProdFlag = 0  -- No Dependency
							Begin
								Set @bRevDepProductFlag = 0  
								Set @ProductName = '' 				
							End
						else if @DepProdFlag = 1  -- Option Based dependency
							Begin
								Select @OptCount1 = Count(*) from NextYearDependencyProducts where PrimaryOptionsID = @SelOptionsID
								if @OptCount1 > 0
									Begin
										Select @optCount2 = Count(*) from NextYearDependencyProducts where PrimaryOptionsID = @SelOptionsID and DependencyOptionsID = @MainOptionsID
										if @optCount2 > 0
											Begin
												Set @bRevDepProductFlag = 0  
												Set @ProductName = '' 				
											end
										else
											Begin
												Set @bRevDepProductFlag = 1  
												Set @ProductName = @ProdName 				
											end
									end
								else
									Begin
										Set @bRevDepProductFlag = 0  
										Set @ProductName = ''
									end
							End
						else if @DepProdFlag = 2  -- Coverage Based Dependency
							Begin
								if @SelCovLevel = @MainCovLevelID
									Begin
										Set @bRevDepProductFlag = 0  
										Set @ProductName = ''
									end
								else
									Begin
										Set @bRevDepProductFlag = 1  
										Set @ProductName = @ProdName 
									end
							end
						else if @DepProdFlag = 3  -- Volume Based Dependecy
							Begin
								Set @ReduceVol = (@MainVolume * @SecPercentage ) / 100
								--Select '@SelVolume ', @SelVolume , '@ReduceVol', @ReduceVol
								if @SelVolume <= @ReduceVol
									Begin
										Set @bRevDepProductFlag = 0  
										Set @ProductName = ''
									end
								else
									Begin
										Set @bRevDepProductFlag = 1  
										Set @ProductName = @ProdName
									end
							end
					End
				else
					Begin
						Set @bRevDepProductFlag = 0  
						Set @ProductName = ''
					end	
			End

        -- if broken, exit  (ttweb 4812)
        if @bRevDepProductFlag = 1
            break

		Fetch next from DepProd into @SecProductsID, @SecOptionsID, @PrimOptionsID, @SecPercentage 
	end	
close DepProd
deallocate DepProd












GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



