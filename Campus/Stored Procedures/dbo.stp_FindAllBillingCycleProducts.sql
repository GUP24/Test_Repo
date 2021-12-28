If exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindAllBillingCycleProducts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindAllBillingCycleProducts]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

-- Ok for Campus 4.0 - PK
CREATE PROCEDURE dbo.stp_FindAllBillingCycleProducts 
(
	@iEmployersID int
)
WITH ENCRYPTION
AS


/*******************************************************************************************************************
FOR:		stp_FindAllBillingCycleProducts
CAMPUS VERSION: 
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
09/19/2003	sdarisipudi	Fix for #4797: Products only that have BillingRules defined
*******************************************************************************************************************/

Select Distinct EBC.BillingCycleID, P.ProductName + ' - ' + isNull(EBC.BillingCycleName,'') as ProductName_BillingCycleName
From 	EmployersBillingCycle EBC 
	Inner Join Products P on P.ProductsID = EBC.ProductsID
Where 	EBC.EmployersID = @iEmployersID
	And EBC.ProductsID in (Select Distinct EBR.ProductsID from EmployersBillingRule EBR 
				where EBR.ProductsID = EBC.ProductsID AND EBR.OptionsID = EBC.OptionsID AND EBR.EmployersID = EBC.EmployersID) -- 9/19, SD

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_FindAllBillingCycleProducts]  TO [eeCampus]
GO