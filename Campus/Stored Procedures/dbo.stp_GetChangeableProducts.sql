SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[stp_GetChangeableProducts]') 
		AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_GetChangeableProducts]
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		GetChangeableProducts
CAMPUS VERSION: 4.5
DATE CREATED:	01/12/2000
AUTHOR: 	Pradeep Kumar
DESCRIPTION	Will return All Product which can be manageble for Employee based on
		Event and Classes. this Function is for Current year.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
01/31/2002	pkumar		Reviewed for Campus4.0
06/02/2002	smannam		Added additional columns to the qurey
06/05/2002	Subhash		Procedure Encrypted
01/09/2003	Pradeep		Add the Logic for COB to support product Order
01/30/2003	Pradeep		Added prorate in select clause
02/05/2004 	yogesh			Added FLex products to the return result
********************************************************************************/

CREATE PROCEDURE [dbo].[stp_GetChangeableProducts]
(
	@eeEventID	int,
	@EmployerID	int,
	@ClassID	int
)
WITH ENCRYPTION
AS

SELECT DISTINCT
	P.ProductsID, 
	P.ProductName, 
	P.eeProductTypeID, 
	p.ProductOrder, 
	P.DependentFlag, 
	P.BeneficiaryFlag, 
	P.TaxBasis, 
	P.DependentCheckflag, 
	p.ProductLongName,
	p.TaxSelectionFlag,
	p.ProductCampusTypeFlag,
	p.BeneficiaryEmployeeFlag,
	p.ConfirmationPageFlag,
	p.Prorate
From Products P inner join EventsProductsConfig E
on P.ProductsID = E.ProductsID and P.EmployersID = E.EmployersID
WHERE E.EmployersID = @EmployerID AND E.eeEventsID = @eeEventID
AND (((((P.ProductView in (2,3)) AND (E.ChangeAll = 1 OR E.ToOptOut = 1 OR E.FromOptOut = 1 OR E.IncreaseOption <> 0
	OR E.DecreaseOption <> 0 OR E.IncreaseCoverage = 1 OR E.DecreaseCoverage = 1))
	OR (P.ProductView in (1,2) and P.BeneficiaryFlag =1))
	And P.ProductsID in (Select Distinct ProductsID from ClassesOptions where eeClassID = @ClassID and EmployersID = @EmployerID))
	or (P.eeProductTypeID = 8 and  (E.ChangeAll = 1 OR E.ToOptOut = 1 OR E.FromOptOut = 1 OR E.IncreaseOption <> 0
	OR E.DecreaseOption <> 0 OR E.IncreaseCoverage = 1 OR E.DecreaseCoverage = 1)))
UNION
Select Distinct
	P.ProductsID, 
	P.ProductName, 
	P.eeProductTypeID, 
	p.ProductOrder, 
	P.DependentFlag, 
	P.BeneficiaryFlag, 
	P.TaxBasis, 
	P.DependentCheckflag, 
	p.ProductLongName,
	p.TaxSelectionFlag,
	p.ProductCampusTypeFlag,
	p.BeneficiaryEmployeeFlag,
	p.ConfirmationPageFlag,
	p.Prorate
From Products P	
WHERE P.EmployersID = @EmployerID and P.ProductView in (2,3) and p.eeProductTypeID in (12,13) and 
	(getdate() between p.ProductPlanStartDate and p.ProductPlanEndDate)
ORDER BY P.ProductOrder


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


GRANT  EXECUTE  ON [dbo].[stp_GetChangeableProducts]  TO [eeCampus]
GO
