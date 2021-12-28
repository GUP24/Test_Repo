SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE stage.task_NextYearDefaultAllocation
	
AS

/**********************************************************************************************************************************************
--ProcedureName	: task_NextYearDefaultAllocation
	-- Purpose	: Assign Automatic Products after AE begins for individuals who have not already received them.
			  Assign Defaults after AE ends for individuals who did not elect them.
	-- Notes	: Replaces stp_NextYearNHDefaultBenefitAllocation
	-- Created By	: Carlis Knight
	-- Created On	: 5/13/2005

	-- Modifications:
	
Date			Name			Description
10/31/2007		Carlis			Complete rewrite of the next year default allocation process
6/10/2009		Subhash			Query added for HSA defaults
**********************************************************************************************************************************************/
SET NOCOUNT ON

DECLARE @tblNextYearDefaultAllocation Table(
	ProcessOrder int identity(1,1),
	PersonsID int, 
	ProductsID int, 
	EmployersID int, 
	HireDate SmallDateTime,
	ProcessFlag tinyint)

-- Automatics
INSERT INTO @tblNextYearDefaultAllocation(PersonsID, ProductsID, EmployersID, HireDate, ProcessFlag)
SELECT	DISTINCT P.personsID, NYP.ProductsID, P.employersID, P.HireDate, 2
FROM 	Persons P  
	INNER JOIN (OEScheduleProducts OESP
			INNER JOIN OESchedules OES on OESP.OESchedulesID = OES.OESchedulesID
			INNER JOIN NextYearProducts NYP on OESP.ProductsID = NYP.ProductsID)
		ON P.eeClassID = OES.eeClassID 
		AND P.EmployersID = OES.EmployersID 
		AND P.EmployersLocationID = OES.EmployersLocationID
	INNER JOIN (NextYearSalaries NYS 
	INNER JOIN NextYearPayCycle NYPC ON NYPC.PayCycleID = NYS.PayCycleID)
		ON P.PersonsID = NYS.PersonsID  
	INNER JOIN EmployerPersonStatus EPS ON P.EmployersID = EPS.EmployersID 
		AND P.eePersonStatusID = EPS.eePersonStatusID 
	LEFT OUTER JOIN NextYearPersonCoverage NYPCov ON P.PersonsID = NYPCov.PersonsID
		AND NYP.ProductsID = NYPCov.ProductsID 
		AND NYPCov.CoverageEndDate IS NULL 
	LEFT OUTER JOIN NextYearDefaultAllocationProcessed NYDAP ON P.PersonsID = NYDAP.PersonsID
		AND NYP.ProductsID = NYDAP.ProductsID
WHERE 	EPS.ReceiveDefaultFlag = 1
	AND NYPCov.PersonsCoverageID IS NULL
 	AND Datediff(day, OES.BeginDate, getdate()) >= 0 -- AE Period start
	AND DateDiff(Day, getDate(), ProductPlanStartDate) > 0
	AND NYP.IsAutomatic = 1
	AND NYDAP.DefaultAllocationID IS NULL

-- Defaults
INSERT INTO @tblNextYearDefaultAllocation(PersonsID, ProductsID, EmployersID, HireDate, ProcessFlag)	
SELECT	DISTINCT P.personsID, NYP.ProductsID, P.employersID, P.HireDate, 1
FROM 	Persons P  
	INNER JOIN EmployersEvents EE ON P.EmployersID = EE.EmployersID
	INNER JOIN (OEScheduleProducts OESP
		INNER JOIN OESchedules OES on OESP.OESchedulesID = OES.OESchedulesID
		INNER JOIN NextYearProducts NYP on OESP.ProductsID = NYP.ProductsID)
			ON P.eeClassID = OES.eeClassID 
			AND P.EmployersID = OES.EmployersID 
			AND P.EmployersLocationID = OES.EmployersLocationID
	INNER JOIN (NextYearSalaries NYS 
	INNER JOIN NextYearPayCycle NYPC ON NYPC.PayCycleID = NYS.PayCycleID)
		ON P.PersonsID = NYS.PersonsID  
	INNER JOIN EmployerPersonStatus EPS ON P.EmployersID = EPS.EmployersID 
		AND P.eePersonStatusID = EPS.eePersonStatusID 
	LEFT OUTER JOIN NextYearPersonCoverage NYPCov ON P.PersonsID = NYPCov.PersonsID
		AND NYP.ProductsID = NYPCov.ProductsID 
		AND NYPCov.CoverageEndDate IS NULL
	LEFT OUTER JOIN EventTracker ET ON P.PersonsID = ET.PersonsID
	LEFT OUTER JOIN NextYearDefaultAllocationProcessed NYDAP ON P.PersonsID = NYDAP.PersonsID
		AND NYP.ProductsID = NYDAP.ProductsID
WHERE 	EPS.ReceiveDefaultFlag = 1					-- This person status receives defaults
	AND NYPCov.PersonsCoverageID IS NULL				-- There is no NY coverage for this person/product
	AND (ET.PersonsID IS NULL OR ET.StatusFlag = 0)			-- There are no open events for this person
	AND EE.eeEventsID = 1
	AND getdate() > dateadd(day,EE.GracePeriod,P.HireDate)		-- The new hire grace period has expired
	AND getdate() > dateadd(day,1,OES.EndDate)			-- The AE Scheduled has expired
	AND DateDiff(Day, getDate(), ProductPlanStartDate) > 0		-- ProductPlanStartDate is in the future
	AND NYP.IsAutomatic = 0						-- The product is not an automatic product
	AND NYDAP.DefaultAllocationID IS NULL

-- HSA default
INSERT INTO @tblNextYearDefaultAllocation(PersonsID, ProductsID, EmployersID, HireDate, ProcessFlag)
SELECT	DISTINCT P.personsID, NYP2.ProductsID, P.employersID, P.HireDate, 1 
FROM Persons P  
	INNER JOIN EmployersEvents EE ON P.EmployersID = EE.EmployersID AND EE.eeEventsID = 1 
	INNER JOIN (OEScheduleProducts OESP
				INNER JOIN OESchedules OES on OESP.OESchedulesID = OES.OESchedulesID
				INNER JOIN NextYearProducts NYP on OESP.ProductsID = NYP.ProductsID)
			ON P.eeClassID = OES.eeClassID 
			AND P.EmployersID = OES.EmployersID 
			AND P.EmployersLocationID = OES.EmployersLocationID
		INNER JOIN NextYearDependencyProducts NYDP ON NYP.ProductsID = NYDP.DependencyProductID
	    INNER JOIN NextYearProducts NYP2 ON NYDP.PrimaryProductID = NYP2.ProductsID -- HSA
		INNER JOIN NextYearDefaultProductCoverage NYDPC ON NYP2.ProductsID = NYDPC.ProductsID --tied to HSA
		INNER JOIN (NextYearSalaries NYS 
					INNER JOIN NextYearPayCycle NYPC ON NYPC.PayCycleID = NYS.PayCycleID)
			ON P.PersonsID = NYS.PersonsID  
		INNER JOIN EmployerPersonStatus EPS ON P.EmployersID = EPS.EmployersID 
			AND P.eePersonStatusID = EPS.eePersonStatusID 
			AND EPS.ReceiveDefaultFlag = 1
      LEFT OUTER JOIN NextYearPersonCoverage pcType2 ON p.PersonsID = pcType2.PersonsID
            AND NYDP.DependencyProductID = pcType2.ProductsID -- med cov
      LEFT OUTER JOIN NextYearPersonCoverage PCov ON p.PersonsID = PCov.PersonsID
            AND NYP2.ProductsID = PCov.ProductsID -- hsa cov
      LEFT OUTER JOIN EventTracker et ON p.PersonsID = et.PersonsID
	  LEFT OUTER JOIN NextYearDefaultAllocationProcessed NYDAP ON P.PersonsID = NYDAP.PersonsID
		AND NYP2.ProductsID = NYDAP.ProductsID
	WHERE NYP2.IsAutomatic = 0                                                                  -- HSA is default, not automatic
      AND (PCov.PersonsCoverageID IS NULL OR PCov.CoverageEndDate IS NOT NULL)                  -- There is no active HSA coverage
	  AND (ET.PersonsID IS NULL OR ET.StatusFlag = 0)	                                        -- There are no open events for this person
	  AND getdate() > dateadd(day,ee.GracePeriod,p.HireDate)                                    -- The new hire grace period has expired
	  AND getdate() > dateadd(day,1,OES.EndDate)												-- The AE Scheduled has expired
	  AND DateDiff(Day, getDate(), NYP.ProductPlanStartDate) > 0								-- Medical ProductPlanStartDate is in the future
	  AND DateDiff(Day, getDate(), NYP2.ProductPlanStartDate) > 0								-- HSA ProductPlanStartDate is in the future
      -- The next 2 lines verifies that there is an active or pending medical coverage
      AND (pcType2.PersonsCoverageID IS NOT NULL AND (pcType2.CoverageEndDate IS NULL OR pcType2.CoverageEndDate > getdate())) 
      AND NYP.eeProductTypeID = 2
      AND NYP2.eeProductTypeID = 14
	  AND NYDAP.DefaultAllocationID IS NULL
	

SELECT	EmployersID, PersonsID, ProductsID, ProcessFlag, HireDate
FROM	@tblNextYearDefaultAllocation


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
