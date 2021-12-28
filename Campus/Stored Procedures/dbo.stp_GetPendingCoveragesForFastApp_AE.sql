 CREATE PROCEDURE stage.stp_GetPendingCoveragesForFastApp_AE
 	@intPersonID int
 AS
  
 /**********************************************************************************************************************************************
 	--ProcedureName	: stp_GetPendingCoveragesForFastApp_AE
 		-- Purpose	: This stored procedure returns a list of pending coverages for NY used for FastApp Processing
 		-- Notes	: { special notes like Spec--ID \ Request ID\TD# for this procedure }
 		-- Created By	:  Yogesh
 		-- Created On	:  7/25/2005
 
 		-- Modifications:
 	
Date		Name		Description
2/10/2010	Carlis		Opened up for LTD and STD
 
 **********************************************************************************************************************************************/
 
 --Begin Test Code 
 /**
 	declare any input\output variables used to test this procedure
 **/
 -- End Test Code
 
 
 --Begin Variable Declaration
 --End Variable Declaration
 
 
 -- Begin Variable Initialization
 -- End Variable Initialization
 BEGIN
 	SET NOCOUNT ON
 
	Select 	ppc.ProductsID,pr.ProductName,pr.FastAppProductType,ppc.OptionsID,op.OptionName,
			ppc.Volume as TotalVolume,
			(ppc.Volume - nypc.Volume) as UnderwritingVolume,
			ppc.CoverageChangeDate,
			ppc.eeEventID,
			ppc.EventDate,
			eeV.FastAppApplicationType,
			op.PolicyNumber as PolicyNumber1,op.GroupNumber as DivisionNumber,
			op.PolicyNumber2 as PolicyNumber2
	from NextYearPendingPersCoverage ppc
		INNER JOIN NextYearProducts pr ON ppc.ProductsID = pr.ProductsID
		INNER JOIN NextYearOptions op ON ppc.OptionsID = op.OptionsID
		INNER JOIN EmployersEvents ee ON ppc.eeEventID = ee.eeEventsID and ppc.EmployersID = ee.EmployersID
		INNER JOIN eeEvents eeV ON ee.eeEventsID = eeV.eeEventsID
		INNER JOIN NextYearPersonCoverage nypc ON nypc.PersonsCoverageID = ppc.PersonsCoverageID
	Where 	(ppc.PersonsID = @intPersonID) and 
			ppc.eeElectionTypeID != 16 and
			isnull(ppc.FastAppStatusFlag,0) in (0,1) and
			pr.FastAppUsedFlag = 1 AND 
			pr.FastAppProductType > 0 and 
			ppc.CoverageEndDate is NULL and
			nypc.CoverageEndDate is NULL
	Order By pr.FastAppProductType
 
 END
 