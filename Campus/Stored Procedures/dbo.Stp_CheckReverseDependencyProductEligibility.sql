
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		CheckReverseDependencyProductEligibility
CAMPUS VERSION: 4.0
DATE CREATED:	01/01/2001
AUTHOR: 	Pradeep Kumar
DESCRIPTION	Will validate for reverse dependency for option and volume based dependency 
		between two products.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	sdarisipudi	Procedure Encrypted
07/11/02	Pk		Event Date will be Treated as Effective date in this SP
08/05/2003    kbeke    ttweb 4812 - If first dependency is broken, need to return then
9/29/2004	Subhash		date logic changed to consider effective date
********************************************************************************/


CREATE Procedure stage.Stp_CheckReverseDependencyProductEligibility
(
@EmployersID int,@PersonsID int ,@MainProductsID int  , @MainOptionsID int , 
@MainCovLevelID int, @MainVolume float(8) , @EventDate smalldatetime, @EventID int, 
@bRevDepProductFlag int output, @ProductName varchar(100) output
)
as


Declare @EffDate smalldatetime
Declare @SecProductsID int
Declare @SecOptionsID int
Declare @SecPercentage float(8)
Declare @PrimOptionsID int
Declare @DepProdFlag int

Declare @PendCount int
Declare @AppCount int
Declare @PCount int
Declare @OptCount1 int
Declare @OptCount2 int
Declare @OptCount3 int

Declare @SelOptionsID int
Declare @SelVolume float(8)
Declare @SelCED smallDatetime
Declare @SelCovLevel int
Declare @Prodname varChar(100)
Declare @ReduceVol Float(8)
Declare @IntDays int

Set nocount on


Set @SelOptionsID =0
Set @SelVolume = 0
Set @SelCovLevel = 0
Set @SelCED = null

Set @bRevDepProductFlag = 0  
Set @ProductName = ''


--Declare @bDepProductFlag int

Set nocount on

--set @EffDate = @EventDate
exec dbo.stp_GetEffectiveDate @PersonsID, @EmployersID, @MainProductsID, @EventID, @EventDate, NULL, @EffDate output, @MainOptionsID
-- ******************** End Coverage Effective Date
Declare  DepProd cursor for
	Select PrimaryProductID, PrimaryOptionsID , DependencyOptionsID, DependencyPercentage from DependencyProducts 
	where DependencyProductID = @MainProductsID and EmployersID = @EmployersID
open DepProd
Fetch next from DepProd into @SecProductsID, @SecOptionsID, @PrimOptionsID, @SecPercentage 
while @@Fetch_Status = 0
	Begin
		Select @PendCount = Count(*) from PendingPersCoverage where PersonsID = @PersonsID and ProductsID = @SecProductsID 
			and EmployersID = @EmployersID 
		if @PendCount > 0 
			Begin 
				Select Top 1 @SelOptionsID = OptionsID , @SelVolume = Volume, @SelCovLevel = eeCoverageLevelsID, 
						@SelCED = CoverageEnddate from PendingPersCoverage where PersonsID = @PersonsID 
						and ProductsID = @SecProductsID and EmployersID = @EmployersID 
						order by CoverageChangeDate Desc
			end
		else
			Begin
				Select @AppCount = Count(*) from AppPersonCoverage where PersonsID = @PersonsID and ProductsID = @SecProductsID 
					and EmployersID = @EmployersID 
				if @AppCount > 0 
					Begin
						Select Top 1 @SelOptionsID = OptionsID , @SelVolume = Volume , @SelCovLevel = eeCoverageLevelsID, 
							@SelCED = CoverageEnddate from AppPersonCoverage where PersonsID = @PersonsID and 
							ProductsID = @SecProductsID and EmployersID = @EmployersID order by 
							CoverageChangeDate, SaveOrder  Desc
						
					end
				else
					Begin
						Select @PCount = count(*) from PersonCoverage where PersonsID = @PersonsID and 
							ProductsID = @SecProductsID and EmployersID = @EmployersID 	
						if @PCount > 0 
							Begin
								Select @SelOptionsID = OptionsID , @SelVolume = Volume , 
									@SelCovLevel = eeCoverageLevelsID, @SelCED = CoverageEnddate from 
									PersonCoverage where PersonsID = @PersonsID and ProductsID = @SecProductsID 
									and EmployersID = @EmployersID 
							end
					end
			end
		--Select 'Sel Option', @SelOptionsID, '@SecProductsID', @SecProductsID
		Select @ProdName = ProductName from Products where ProductsID = @SecProductsID and EmployersID = @EmployersID
		if @SelOptionsID > 0 
			Begin
				If @SelCED is null or @SelCED > @EffDate
					Begin
						Select @DepProdFlag = DependencyProductFlag from Options where OptionsID = @SelOptionsID 
							and ProductsID = @SecProductsID and EmployersID = @EmployersID
						--Select 'Dep Flag', @DepProdFlag
						if @DepProdFlag = 0  -- No Dependency
							Begin
								Set @bRevDepProductFlag = 0  
								Set @ProductName = '' 				
							End
						else if @DepProdFlag = 1  -- Option Based dependency
							Begin
								Select @OptCount1 = Count(*) from DependencyProducts where 
									PrimaryOptionsID = @SelOptionsID
								--Select '@OptCount1',@OptCount1
								if @OptCount1 > 0
									Begin
										Select @optCount2 = Count(*) from DependencyProducts 
											where PrimaryOptionsID = @SelOptionsID and 
											DependencyOptionsID = @MainOptionsID
										--Select '@optCount2', @optCount2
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
							--Select 'Dep', @bRevDepProductFlag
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

        -- if 1, return now, as a dependency will be broken, otherwise, continue with next product
        if @bRevDepProductFlag = 1    
            break

		Fetch next from DepProd into @SecProductsID, @SecOptionsID, @PrimOptionsID, @SecPercentage 
	end	
close DepProd
deallocate DepProd

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO




