if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[task_DefaultAllocation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_DefaultAllocation]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.task_DefaultAllocation

AS
/********************************************************************************
PURPOSE:	Selects person/product for automatic/default allocation
CAMPUS VERSION: 6.6 
DATE CREATED:	[05/12/2005]
AUTHOR: 	Carlis Knight

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
3/26/2008	Carlis		TD8355 - Defaults running before grace period expired
***********************************************************************************/

SET NOCOUNT ON

-- Begin Variable Declaration Section
DECLARE @tblDefaultAllocation Table(
	PersonsID int,
	ProductsID int,
	EmployersID int)
-- End Variable Declaration Section

-- Automatics
INSERT INTO @tblDefaultAllocation
SELECT	DISTINCT p.personsID, prod.ProductsID, p.employersID
FROM 	Persons P  
	INNER JOIN ClassesOptions co ON p.eeClassID = co.eeClassID and p.EmployersID = co.EmployersID
	INNER JOIN Products prod ON co.ProductsID = prod.ProductsID
	INNER JOIN DefaultProductCoverage dpc ON prod.ProductsID = dpc.ProductsID
	INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID 
		AND p.eePersonStatusID = eps.eePersonStatusID 
	LEFT OUTER JOIN PersonCoverage PCov ON p.PersonsID = PCov.PersonsID
		AND prod.ProductsID = PCov.ProductsID 
	LEFT OUTER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID
		AND prod.ProductsID = apc.ProductsID
WHERE 	eps.ReceiveDefaultFlag = 1
	AND prod.IsAutomatic = 1
	AND (PCov.PersonsCoverageID IS NULL OR PCov.CoverageEndDate IS NOT NULL)
	AND apc.PersonsCoverageID IS NULL
	AND ProductPlanStartDate < getdate()
	AND ProductPlanEndDate > getdate()
	AND (prod.ProductTerminationDate IS NULL OR prod.ProductTerminationDate > getdate())

-- Defaults
INSERT INTO @tblDefaultAllocation
SELECT	DISTINCT p.personsID, prod.ProductsID, p.employersID
FROM 	Persons P  
	INNER JOIN ClassesOptions co ON p.eeClassID = co.eeClassID and p.EmployersID = co.EmployersID
	INNER JOIN Products prod ON co.ProductsID = prod.ProductsID
	INNER JOIN DefaultProductCoverage dpc ON prod.ProductsID = dpc.ProductsID
	INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID 
		AND p.eePersonStatusID = eps.eePersonStatusID 
	INNER JOIN EmployersEvents ee ON p.EmployersID = ee.EmployersID
	LEFT OUTER JOIN PersonCoverage PCov ON p.PersonsID = PCov.PersonsID
		AND prod.ProductsID = PCov.ProductsID 
	LEFT OUTER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID
		AND prod.ProductsID = apc.ProductsID
	LEFT OUTER JOIN EventTracker et ON p.PersonsID = et.PersonsID AND et.StatusFlag > 0
WHERE 	eps.ReceiveDefaultFlag = 1
	AND ee.eeEventsID = 1
	AND prod.IsAutomatic = 0
	AND (PCov.PersonsCoverageID IS NULL OR PCov.CoverageEndDate IS NOT NULL)
	AND apc.PersonsCoverageID IS NULL
	AND ProductPlanStartDate < getdate()
	AND ProductPlanEndDate > getdate()
	AND (prod.ProductTerminationDate IS NULL OR prod.ProductTerminationDate > getdate())
	AND getdate() > dateadd(day,ee.GracePeriod,p.HireDate)		-- The new hire grace period has expired
	AND et.PersonsID IS NULL									-- There are no open events for this person

-- HSA default
INSERT INTO @tblDefaultAllocation
SELECT	DISTINCT p.personsID, prod2.ProductsID, p.employersID
	FROM Persons P  
      INNER JOIN ClassesOptions co ON p.eeClassID = co.eeClassID and p.EmployersID = co.EmployersID
      INNER JOIN Products prod ON co.ProductsID = prod.ProductsID -- Medical
      INNER JOIN DependencyProducts dp ON prod.ProductsID = dp.DependencyProductID
      INNER JOIN Products prod2 ON dp.PrimaryProductID = prod2.ProductsID -- HSA
      INNER JOIN DefaultProductCoverage dpc ON prod2.ProductsID = dpc.ProductsID --tied to HSA
	  INNER JOIN PayCycle pc ON p.PayCycleID = pc.PayCycleID
      INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID 
            AND p.eePersonStatusID = eps.eePersonStatusID 
			AND eps.ReceiveDefaultFlag = 1
      INNER JOIN EmployersEvents ee ON p.EmployersID = ee.EmployersID AND ee.eeEventsID = 1
      LEFT OUTER JOIN PersonCoverage pcType2 ON p.PersonsID = pcType2.PersonsID
            AND dp.DependencyOptionsID = pcType2.OptionsID -- med cov
      LEFT OUTER JOIN AppPersonCoverage apcType2 ON p.PersonsID = apcType2.PersonsID
            AND dp.DependencyOptionsID = apcType2.OptionsID -- med cov app
      LEFT OUTER JOIN PersonCoverage PCov ON p.PersonsID = PCov.PersonsID
            AND prod2.ProductsID = PCov.ProductsID -- hsa cov
      LEFT OUTER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID
            AND prod2.ProductsID = apc.ProductsID -- hsa cov app
      LEFT OUTER JOIN EventTracker et ON p.PersonsID = et.PersonsID AND et.StatusFlag > 0
	WHERE prod2.IsAutomatic = 0                                                                 -- HSA is default, not automatic
      AND (PCov.PersonsCoverageID IS NULL OR PCov.CoverageEndDate IS NOT NULL)                  -- There is no active HSA coverage
      AND apc.PersonsCoverageID IS NULL                                                         -- There is no pending HSA coverage
      AND prod.ProductPlanStartDate < getdate()                                                 -- Medical product is within plan dates
      AND prod.ProductPlanEndDate > getdate()                                                   -- Medical product is within plan dates
      AND prod2.ProductPlanStartDate < getdate()                                                -- HSA product is within plan dates
      AND prod2.ProductPlanEndDate > getdate()                                                  -- HSA product is within plan dates
      AND (prod.ProductTerminationDate IS NULL OR prod.ProductTerminationDate > getdate())      -- Medical product is active
      AND (prod2.ProductTerminationDate IS NULL OR prod2.ProductTerminationDate > getdate())    -- HSA product is active
      AND getdate() > dateadd(day,ee.GracePeriod,p.HireDate)                                    -- The new hire grace period has expired
      AND et.PersonsID IS NULL                                                                  -- There are no open events for this person
      -- The next 2 lines verifies that there is an active or pending medical coverage
      AND ((pcType2.PersonsCoverageID IS NOT NULL AND (pcType2.CoverageEndDate IS NULL OR pcType2.CoverageEndDate > getdate())) 
            OR (apcType2.PersonsCoverageID IS NOT NULL AND (apcType2.CoverageEndDate IS NULL OR apcType2.CoverageEndDate > getdate())))
      AND prod.eeProductTypeID = 2
      AND prod2.eeProductTypeID = 14

SELECT 	PersonsID, ProductsID, EmployersID 
FROM 	@tblDefaultAllocation
ORDER BY PersonsID, ProductsID

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO