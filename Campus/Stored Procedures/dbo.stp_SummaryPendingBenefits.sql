SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_SummaryPendingBenefits]') 
		AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_SummaryPendingBenefits]
GO
CREATE PROCEDURE [dbo].[stp_SummaryPendingBenefits]

(
	@intPersonsId INT,
	@intInterOfficeID INT
)
/******************************************************************************************
PROCEDURE NAME:	stp_SummaryPendingBenefits
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
WITH ENCRYPTION
AS
SELECT 	AppPersonCoverage.AppPersonRecordID,
	Products.ProductOrder
FROM AppPersonCoverage
	INNER JOIN Products ON AppPersonCoverage.ProductsID = Products.productsID
	AND AppPersonCoverage.EmployersID = Products.EmployersID 
WHERE PersonsID = @intPersonsId 
AND AppPersonCoverage.eeApprovalFlagID <> 4 
ORDER BY productOrder, CoverageBeginDate

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_SummaryPendingBenefits]  TO [eeCampus]
GO