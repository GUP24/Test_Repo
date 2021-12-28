SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PendingPersCoverageByPersProdAndEmp]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PendingPersCoverageByPersProdAndEmp]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PendingPersCoverageByPersProdAndEmp
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PendingPersCoverageByPersProdAndEmp]
(
	@intPersonsID	INT,
	@intProductsId	INT,
	@intEmpID	INT
)
WITH ENCRYPTION
AS
 
SELECT 	PC.ProductsID,
	PC.PersonsID,
	PC.OptionsID,
	PC.EmployersID,
	PC.eeCoverageLevelsID,
	PC.Volume,
	PR.ProductName,
	PC.CoverageBeginDate,
	PC.CoverageChangeDate,
	PC.CoverageEndDate,
	PC.MonthlyCostPre,	
	PC.PayPeriodCostPre,
	PC.MonthlyCostPost,	
	PC.PayPeriodCostPost,
	PC.MonthlyPremium,
	OP.OptOutFlag,
	OP.OptionProcessOrder,
	PR.TaxBasis, 
	OP.CarrierLink, 
	OP.LockOutMonths, 
	OP.LockInMonths, 
	PC.PersonsCoverageID, 
	PR.ViewCostFlag,
	OP.OptionName, 
	PR.ShowVolumeFlag, 
	PR.eeProductTypeID,  
	PC.eeApprovalFlagID, 
	PC.PendingPersRecordID, 
	OC.CoverageName, 
	PR.ProductView,
	PR.ProductLongName,
	PR.ProductPlanEndDate, 
	OP.OptionDisplayOrder, 
	PC.ProofDocument
FROM PendingPersCoverage PC INNER JOIN Options OP ON PC.OptionsID = OP.OptionsID 
AND PC.EmployersID = OP.EmployersID INNER Join Products PR ON PC.ProductsID = PR.ProductsID 
AND PC.EmployersID = PR.EmployersID LEFT OUTER JOIN OptionsCoverageLevels OC ON PC.eeCoverageLevelsID = OC.eeCoverageLevelsID
AND PC.OptionsID = OC.OptionsID 
WHERE PC.PersonsID = @intPersonsID
AND PC.ProductsID = @intProductsId
AND PC.EmployersID = @intEmpID

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PendingPersCoverageByPersProdAndEmp]  TO [eeCampus]
GO