SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_SummaryPendingBenefits_PPC]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_SummaryPendingBenefits_PPC]
GO
CREATE PROCEDURE [dbo].[stp_SummaryPendingBenefits_PPC]
(
	@intPersonsID	INT
)
/******************************************************************************************
PROCEDURE NAME:	stp_SummaryPendingBenefits_PPC
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
WITH ENCRYPTION
AS
   
SELECT 	PendingPersCoverage.PendingPersRecordID,
	Products.ProductOrder 
FROM 	PendingPersCoverage 
INNER JOIN Products ON PendingPersCoverage.ProductsID = Products.productsID 
AND PendingPersCoverage.EmployersID = Products.EmployersID 
WHERE PersonsID = @intPersonsID
AND PendingPersCoverage.eeApprovalFlagID <> 4 
ORDER BY 	ProductOrder, 
		CoverageBeginDate
    
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_SummaryPendingBenefits_PPC]  TO [eeCampus]
GO