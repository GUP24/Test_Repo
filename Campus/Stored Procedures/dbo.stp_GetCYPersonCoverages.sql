/********************************************************************************
FOR:		GetCYPersonCoverages
CAMPUS VERSION: 4.5
DATE CREATED:	06/03/2002
AUTHOR: 	Subhash Darisipudi
DESCRIPTION:	Will return the recordset for Person coverage information from Pending, 
		Approval, current or consolidated based on flag 	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/04/02	Subhash		Procedure Encrypted
01/26/2004	yogesh			changed for flex inplementation
04/07/2004	yogesh			changed for td#385, for flex credits the PayPeriod Costs are not being displayed correctly.
							all costs should be displayed as negative for flex credit product.
04/30/2004	yogesh			added CoverageCostChangeDate to the selection list						
08/02/2004	yogesh			added a new table flag(5) to return the CY enrollment for AE pages
08/03/2004	subhash		Pending Record indentification returned TD #1152
11/12/2004	yogesh			added new fields as a prt of TD 1952 fix that required credit cost and showvolume flag to 
								work on CY enrollment section on AE pages. The select list for tableflag = 5 was changed.
7/18/2005	yogesh		added new fields to the pendingperscoverage return (tableflag = 3), these fields are related to the
						FastApp processing, New TableFlag = 6
2/10/2010	carlis		Open up FastApp for LTD and STD
********************************************************************************/

CREATE PROCEDURE stage.stp_GetCYPersonCoverages(
 @vUILogonID int,
 @vEmployersID int,
 @vProductsID int,
 @vTableFlag int
)
AS

/**

declare @vUILogonID int,
 @vEmployersID int,
 @vProductsID int,
 @vTableFlag int

set @vUILogonID = 215126
Set @vEmployersID = 75
Set @vproductsID = 1206
Set @vTableFlag = 4


**/

set nocount on
if (@vTableFlag = 1) -- PersonCoverage Table
begin
	SELECT 	PersonCoverage.ProductsID, PersonCoverage.OptionsID, PersonCoverage.eeCoverageLevelsID, PersonCoverage.PersonsID, PersonCoverage.Volume, 
		Products.ProductName, PersonCoverage.CoverageBeginDate, PersonCoverage.CoverageChangeDate, PersonCoverage.CoverageEndDate, 
		PersonCoverage.MonthlyPremium, PersonCoverage.PayPeriodCostPre, PersonCoverage.PayPeriodCostPost, PersonCoverage.MonthlyCostPre, 
		Case Products.eeProductTypeID When 12 then -PersonCoverage.MonthlyCostPost Else PersonCoverage.MonthlyCostPost End as MonthlyCostPost, 
		Options.OptOutFlag, Options.OptionProcessOrder, Products.ViewCostFlag, Products.ProductView, 
		Products.TaxBasis, EmployersEvents.ProofRequired, Products.eeProductTypeID, Options.CarrierLink, Options.LockOutMonths, 
		Options.LockInMonths, PersonCoverage.DataChangeDate, PersonCoverage.PersonsCoverageID, PersonCoverage.TaxFlag, Options.OptionName, 
		Products.ShowVolumeFlag, Products.ProductLongName, Products.eeProductTypeID,  OptionsCoverageLevels.CoverageName, TableFlag = 1, 
		PersonCoverage.EmployersID, ProofDocument = NULL, ProofRequiredDate = NULL, eeApprovalFlagID = NULL,  AppPersonRecordID = NULL, 
		Products.ProductView, Options.OptionDisplayOrder, PersonCoverage.ReasonID, PersonCoverage.ReasonText,
		Options.CarrierLinkDescription, Options.PhysicianFindLink,CoverageCostChangeDate,
		Case When (Select count(*) from PendingPersCoverage 
			   Where PersonsCoverageID = PersonCoverage.PersonsCoverageID And eeApprovalFlagID = 2 
				And AppPersonRecordID Not In (Select AppPersonRecordID From AppPersonCoverage Where PersonsCoverageID = PersonCoverage.PersonsCoverageID And eeEventID = PersonCoverage.eeEventID)
				And eeEventID = PersonCoverage.eeEventID) = 1 then 1 Else 0 End As PendingRecExists
	FROM 	PersonCoverage INNER JOIN  Options 
		ON PersonCoverage.OptionsID = Options.OptionsID AND PersonCoverage.EmployersID = Options.EmployersID 
		INNER JOIN Products 
		ON  PersonCoverage.ProductsID = Products.ProductsID AND PersonCoverage.EmployersID = Products.EmployersID 
		INNER JOIN EmployersEvents 
		ON EmployersEvents.EmployersID = PersonCoverage.EmployersID and EmployersEvents.eeEventsID = PersonCoverage.eeEventID
		LEFT OUTER JOIN OptionsCoverageLevels 
		ON PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID  AND 
		PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID
	WHERE 	(PersonCoverage.PersonsID =@vUILogonID) AND (PersonCoverage.ProductsID = @vProductsID) 
		AND  (PersonCoverage.EmployersID = @vEmployersID) 
end

if (@vTableFlag = 2) -- AppPersonCoverage Table
begin

	SELECT 	APC.ProductsID, APC.OptionsID, APC.eeCoverageLevelsID, APC.PersonsID, APC.Volume, Products.ProductName, 
		APC.CoverageBeginDate, APC.DataChangeDate, APC.CoverageChangeDate,  APC.CoverageEndDate, APC.MonthlyPremium,  
		APC.PayPeriodCostPre, APC.PayPeriodCostPost, APC.MonthlyCostPre, APC.MonthlyCostPost,  EmployersEvents.ProofRequired,
		Options.OptOutFlag, Options.OptionProcessOrder, Products.ViewCostFlag, Products.ProductView, Products.TaxBasis, 
		Options.CarrierLink, Options.LockOutMonths, Options.LockInMonths, APC.PersonsCoverageID, APC.TaxFlag, 
		Options.OptionName, Products.ShowVolumeFlag,  Products.ProductLongName, Products.eeProductTypeID, 
		OptionsCoverageLevels.CoverageName, TableFlag = 2, APC.EmployersID, APC.ProofDocument, APC.ProofRequiredDate, 
		APC.eeApprovalFlagID,  APC.AppPersonRecordID, Products.ProductView, Options.OptionDisplayOrder , APC.ReasonID, APC.ReasonText,
		Options.CarrierLinkDescription, Options.PhysicianFindLink,CoverageCostChangeDate,
		Case When (Select count(*) from PendingPersCoverage 
			   where PersonsCoverageID = APC.PersonsCoverageID And eeApprovalFlagID = 2 
				And AppPersonRecordID = APC.AppPersonRecordID And eeEventID = APC.eeEventID) = 1 then 1 Else 0 End As PendingRecExists
	FROM 	AppPersonCoverage APC INNER JOIN Options ON  APC.OptionsID = Options.OptionsID AND  APC.EmployersID = Options.EmployersID 
		INNER   JOIN Products 
		ON  APC.ProductsID = Products.ProductsID AND  APC.EmployersID = Products.EmployersID 
		INNER JOIN EmployersEvents 
		ON EmployersEvents.EmployersID = APC.EmployersID and EmployersEvents.eeEventsID = APC.eeEventID
		LEFT OUTER JOIN OptionsCoverageLevels 
		ON  APC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID  AND   APC.OptionsID = OptionsCoverageLevels.OptionsID
	WHERE (APC.PersonsID =@vUILogonID) AND (APC.ProductsID = @vProductsID) AND (APC.EmployersID = @vEmployersID) 
		AND (Products.eeProducttypeID not in (12,13))
		ORDER BY SaveOrder
end

if (@vTableFlag = 3) -- PendingPersonCoverage Table
begin
	SELECT 	PPC.ProductsID, PPC.OptionsID, PPC.eeCoverageLevelsID, PPC.PersonsID, PPC.Volume, PR.ProductName, 
		PPC.CoverageBeginDate, PPC.DataChangeDate, PPC.CoverageChangeDate, PPC.CoverageEndDate, PPC.MonthlyPremium, 
		PPC.PayPeriodCostPre, PPC.PayPeriodCostPost, PPC.MonthlyCostPre, PPC.MonthlyCostPost, OP.OptOutFlag, 
		OP.OptionProcessOrder, PR.ViewCostFlag, PR.ProductView, PR.TaxBasis, OP.CarrierLink, OP.LockOutMonths, 
		OP.LockInMonths, PPC.PersonsCoverageID, PPC.TaxFlag, OP.OptionName, PR.ShowVolumeFlag, PR.ProductLongName, 
		PR.eeProductTypeID, OC.CoverageName,  EmployersEvents.ProofRequired, TableFlag = 3, PPC.EmployersID, 
		PPC.ProofDocument, PPC.ProofRequiredDate,  PPC.eeApprovalFlagID, AppPersonRecordID = PPC.PendingPersRecordID, 
		PR.ProductView, OP.OptionDisplayOrder, PPC.ReasonID, PPC.ReasonText,
		OP.CarrierLinkDescription, OP.PhysicianFindLink,CoverageCostChangeDate,
		-1 AS PendingRecExists
	FROM 	PendingPersCoverage PPC INNER JOIN Options OP ON PPC.OptionsID = OP.OptionsID AND PPC.EmployersID = OP.EmployersID 
		INNER Join Products PR 
		ON PPC.ProductsID = PR.ProductsID AND PPC.EmployersID = PR.EmployersID 
		INNER JOIN EmployersEvents 
		ON EmployersEvents.EmployersID = PPC.EmployersID and EmployersEvents.eeEventsID = PPC.eeEventID
		LEFT outer Join OptionsCoverageLevels OC 
		ON PPC.eeCoverageLevelsID = OC.eeCoverageLevelsID  AND PPC.OptionsID = OC.OptionsID 
	WHERE (PPC.PersonsID = @vUILogonID) AND (PPC.ProductsID = @vProductsID) AND (PPC.EmployersID = @vEmployersID)
end

if (@vTableFlag = 4) -- PersonCoverage, AppPersonCoverage, PendingPersonCoverage Tables
begin
	
	(SELECT PersonCoverage.ProductsID, PersonCoverage.OptionsID, PersonCoverage.eeCoverageLevelsID, PersonCoverage.PersonsID, 
		PersonCoverage.Volume, Products.ProductName, PersonCoverage.CoverageBeginDate, PersonCoverage.CoverageChangeDate, 
		PersonCoverage.CoverageEndDate, PersonCoverage.MonthlyPremium, 
		Case Products.eeProductTypeID When 12 Then -PersonCoverage.PayPeriodCostPre Else PersonCoverage.PayPeriodCostPre End as PayPeriodCostPre,
		Case Products.eeProductTypeID When 12 Then -PersonCoverage.PayPeriodCostPost Else PersonCoverage.PayPeriodCostPost End as PayPeriodCostPost,
		Case Products.eeProductTypeID When 12 then -PersonCoverage.MonthlyCostPre Else PersonCoverage.MonthlyCostPre End as MonthlyCostPre, 
		Case Products.eeProductTypeID When 12 then -PersonCoverage.MonthlyCostPost Else PersonCoverage.MonthlyCostPost End as MonthlyCostPost, 
		Options.OptOutFlag, Options.OptionProcessOrder, 
		Products.ViewCostFlag, Products.ProductView, Products.TaxBasis, Options.CarrierLink, Options.LockOutMonths, 
		Options.LockInMonths, PersonCoverage.DataChangeDate, PersonCoverage.PersonsCoverageID, PersonCoverage.TaxFlag, 
		Options.OptionName, Products.ShowVolumeFlag, Products.ProductLongName, Products.eeProductTypeID,  
		OptionsCoverageLevels.CoverageName,  EmployersEvents.ProofRequired, TableFlag = 1, PersonCoverage.EmployersID, 
		ProofDocument = NULL, ProofRequiredDate = NULL, eeApprovalFlagID = NULL,  AppPersonRecordID = NULL, Products.ProductView, 
		Options.OptionDisplayOrder, PersonCoverage.ReasonID, PersonCoverage.ReasonText,
		Options.CarrierLinkDescription, Options.PhysicianFindLink,CoverageCostChangeDate,
		Case When (Select count(*) from PendingPersCoverage 
			   Where PersonsCoverageID = PersonCoverage.PersonsCoverageID And eeApprovalFlagID = 2 
				And AppPersonRecordID Not In (Select AppPersonRecordID From AppPersonCoverage 
								Where PersonsCoverageID = PersonCoverage.PersonsCoverageID And eeEventID = PersonCoverage.eeEventID)
				And eeEventID = PersonCoverage.eeEventID) = 1 then 1 Else 0 End As PendingRecExists
	FROM 	PersonCoverage INNER JOIN  Options 
		ON PersonCoverage.OptionsID = Options.OptionsID AND PersonCoverage.EmployersID = Options.EmployersID 
		INNER JOIN Products 
		ON  PersonCoverage.ProductsID = Products.ProductsID AND PersonCoverage.EmployersID = Products.EmployersID 
		INNER JOIN EmployersEvents 
		ON EmployersEvents.EmployersID = PersonCoverage.EmployersID and EmployersEvents.eeEventsID = PersonCoverage.eeEventID
		LEFT OUTER JOIN OptionsCoverageLevels 
		ON PersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID  AND 
		PersonCoverage.OptionsID = OptionsCoverageLevels.OptionsID
	WHERE 	(PersonCoverage.PersonsID =@vUILogonID) AND (PersonCoverage.ProductsID = @vProductsID) AND  (PersonCoverage.EmployersID = @vEmployersID) 
	UNION
	SELECT 	APC.ProductsID, APC.OptionsID, APC.eeCoverageLevelsID, APC.PersonsID, APC.Volume, Products.ProductName, APC.CoverageBeginDate,  
		APC.CoverageChangeDate,  APC.CoverageEndDate, APC.MonthlyPremium,
		Case Products.eeProductTypeID When 12 Then -APC.PayPeriodCostPre Else APC.PayPeriodCostPre End as PayPeriodCostPre,
		Case Products.eeProductTypeID When 12 Then -APC.PayPeriodCostPost Else APC.PayPeriodCostPost End as PayPeriodCostPost,		
		Case Products.eeProductTypeID When 12 then -APC.MonthlyCostPre Else APC.MonthlyCostPre End as MonthlyCostPre, 
		Case Products.eeProductTypeID When 12 then -APC.MonthlyCostPost Else APC.MonthlyCostPost End as MonthlyCostPost, 
		Options.OptOutFlag, Options.OptionProcessOrder, Products.ViewCostFlag, Products.ProductView, Products.TaxBasis, 
		Options.CarrierLink, Options.LockOutMonths, Options.LockInMonths, APC.DataChangeDate, APC.PersonsCoverageID, APC.TaxFlag, 
		Options.OptionName, Products.ShowVolumeFlag,  Products.ProductLongName, Products.eeProductTypeID, OptionsCoverageLevels.CoverageName, 
		EmployersEvents.ProofRequired, TableFlag = 2, APC.EmployersID, APC.ProofDocument, APC.ProofRequiredDate, APC.eeApprovalFlagID,  
		APC.AppPersonRecordID, Products.ProductView, Options.OptionDisplayOrder, APC.ReasonID, APC.ReasonText,
		Options.CarrierLinkDescription, Options.PhysicianFindLink,CoverageCostChangeDate,
		Case When (Select count(*) from PendingPersCoverage 
			   Where PersonsCoverageID = APC.PersonsCoverageID And eeApprovalFlagID = 2 
				And AppPersonRecordID = APC.AppPersonRecordID And eeEventID = APC.eeEventID) = 1 And APC.eeApprovalFlagID = 1 then 1 Else 0 End As PendingRecExists
	FROM 	AppPersonCoverage APC INNER JOIN Options ON  APC.OptionsID = Options.OptionsID AND  APC.EmployersID = Options.EmployersID 
		INNER   JOIN Products 
		ON  APC.ProductsID = Products.ProductsID AND  APC.EmployersID = Products.EmployersID 
		INNER JOIN EmployersEvents 
		ON EmployersEvents.EmployersID = APC.EmployersID and EmployersEvents.eeEventsID = APC.eeEventID
		LEFT OUTER JOIN OptionsCoverageLevels 
		ON  APC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID  AND   APC.OptionsID = OptionsCoverageLevels.OptionsID
	WHERE 	(APC.PersonsID =@vUILogonID) AND (APC.ProductsID = @vProductsID) AND (APC.EmployersID = @vEmployersID) 
	--AND (Products.eeProducttypeID not in (12,13))  Display all approved future effective records for Flex and Excess Credits
		--ORDER BY SaveOrder
	UNION	
	SELECT 	PPC.ProductsID, PPC.OptionsID, PPC.eeCoverageLevelsID, PPC.PersonsID, PPC.Volume, PR.ProductName, PPC.CoverageBeginDate, 
		PPC.CoverageChangeDate, PPC.CoverageEndDate, PPC.MonthlyPremium, PPC.PayPeriodCostPre, PPC.PayPeriodCostPost, PPC.MonthlyCostPre, 
		PPC.MonthlyCostPost, OP.OptOutFlag, OP.OptionProcessOrder, PR.ViewCostFlag, PR.ProductView, PR.TaxBasis, OP.CarrierLink, 
		OP.LockOutMonths, OP.LockInMonths, PPC.DataChangeDate, PPC.PersonsCoverageID, PPC.TaxFlag, OP.OptionName, PR.ShowVolumeFlag, 
		PR.ProductLongName, PR.eeProductTypeID, OC.CoverageName,  EmployersEvents.ProofRequired, TableFlag = 3, PPC.EmployersID, 
		PPC.ProofDocument, PPC.ProofRequiredDate,  PPC.eeApprovalFlagID, AppPersonRecordID = PPC.PendingPersRecordID, PR.ProductView, 
		OP.OptionDisplayOrder, PPC.ReasonID, PPC.ReasonText,
		OP.CarrierLinkDescription, OP.PhysicianFindLink,CoverageCostChangeDate,
		-1 AS PendingRecExists
	FROM 	PendingPersCoverage PPC INNER JOIN Options OP ON PPC.OptionsID = OP.OptionsID AND PPC.EmployersID = OP.EmployersID 
		INNER Join Products PR 
		ON PPC.ProductsID = PR.ProductsID AND PPC.EmployersID = PR.EmployersID 
		INNER JOIN EmployersEvents 
		ON EmployersEvents.EmployersID = PPC.EmployersID and EmployersEvents.eeEventsID = PPC.eeEventID
		LEFT outer Join OptionsCoverageLevels OC 
		ON PPC.eeCoverageLevelsID = OC.eeCoverageLevelsID  AND PPC.OptionsID = OC.OptionsID 
	WHERE 	(PPC.PersonsID = @vUILogonID) AND (PPC.ProductsID = @vProductsID) AND (PPC.EmployersID = @vEmployersID))
	ORDER BY TableFlag

end

if (@vTableFlag = 5)
	begin
		if exists (Select * from AppPersonCoverage Where PersonsID = @vUILogonID and ProductsID = @vProductsID and eeApprovalFlagID = 1 and 
					CoverageEndDate is Null)
			Select top 1 	p.ProductName,o.OptionName,ocl.CoverageName,p.eeProductTypeID,TableFlag = 2,
						apc.Volume as CoverageAmount,apc.GoalAmount,apc.CoverageChangeDate,
						Case When (apc.TaxFlag = 1) then PayPeriodCostPre Else PayPeriodCostPost End as PayCost,
						apc.PersonsCoverageID,apc.AppPersonRecordID,p.ShowVolumeFlag,p.ViewCostFlag
			from AppPersonCoverage apc 
					INNER JOIN Products p ON apc.ProductsID = p.ProductsID
					INNER JOIN Options o ON apc.OptionsID = o.OptionsID
					LEFT OUTER JOIN OptionsCoverageLevels ocl ON apc.OptionsID = ocl.OptionsID and apc.eeCoverageLevelsID = ocl.eeCoverageLevelsID
			Where apc.PersonsID = @vUILogonID and apc.ProductsID = @vProductsID and eeApprovalFlagID = 1 and CoverageEndDate is null
			Order by SaveOrder Desc
		Else
			Select top 1	p.ProductName,o.OptionName,ocl.CoverageName,p.eeProductTypeID,TableFlag = 1,
						pc.Volume as CoverageAmount,pc.GoalAmount,pc.CoverageChangeDate,
						Case When (pc.TaxFlag = 1) then PayPeriodCostPre Else PayPeriodCostPost End as PayCost,
						pc.PersonsCoverageID,AppPersonRecordID = -1,p.ShowVolumeFlag,p.ViewCostFlag
			from PersonCoverage pc 
					INNER JOIN Products p ON pc.ProductsID = p.ProductsID
					INNER JOIN Options o ON pc.OptionsID = o.OptionsID
					LEFT OUTER JOIN OptionsCoverageLevels ocl ON pc.OptionsID = ocl.OptionsID and pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID
			Where pc.PersonsID = @vUILogonID and pc.ProductsID = @vProductsID and CoverageEndDate is null
	end

If (@vTableFlag = 6)
	Begin
		Select 	ppc.ProductsID,pr.eeProductTypeID,pr.ProductName,pr.FastAppProductType,ppc.OptionsID,op.OptionName,
				ppc.eeApprovalFlagID,ppc.Volume as TotalVolume,
				(ppc.Volume - (Case When ppc.AppPersonRecordID > 0 then apc.Volume Else pc.Volume End)) as UnderwritingVolume,
				ppc.CoverageChangeDate,
				ppc.eeEventID,
				ppc.EventDate,
				eeV.FastAppApplicationType,
				op.PolicyNumber as PolicyNumber1,op.GroupNumber as DivisionNumber,
				op.PolicyNumber2 as PolicyNumber2
		from PendingPersCoverage ppc
			INNER JOIN Products pr ON ppc.ProductsID = pr.ProductsID
			INNER JOIN Options op ON ppc.OptionsID = op.OptionsID
			INNER JOIN EmployersEvents ee ON ppc.eeEventID = ee.eeEventsID and ppc.EmployersID = ee.EmployersID
			INNER JOIN eeEvents eeV ON ee.eeEventsID = eeV.eeEventsID
			LEFT OUTER JOIN AppPersonCoverage apc ON ppc.AppPersonRecordID = apc.AppPersonRecordID and apc.CoverageEndDate is NULL
			LEFT OUTER JOIN PersonCoverage pc ON ppc.PersonsID = pc.PersonsID and ppc.ProductsID = pc.ProductsID and pc.CoverageEndDate is NULL
		Where 	(ppc.PersonsID = @vUILogonID) and 
				(ppc.ProductsID = @vProductsID) and
				(ppc.EmployersID = @vEmployersID) and
				ppc.eeElectionTypeID != 16 and
				isnull(ppc.FastAppStatusFlag,0) in (0,1) and
				pr.FastAppProductType > 0 and 
				pr.FastAppUsedFlag = 1 and
				ppc.CoverageEndDate is NULL
		Order By pr.FastAppProductType
	End

