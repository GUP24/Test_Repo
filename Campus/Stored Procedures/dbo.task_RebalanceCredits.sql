if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[task_RebalanceCredits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_RebalanceCredits]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.task_RebalanceCredits
 
AS

SET NOCOUNT ON

-- Begin Variable Declaration Section
DECLARE	@tblFlexCredits Table(
	ProcessOrder int identity(1,1),
	PersonsID int,
	EmployersID int,
	NextYearFlag tinyint,
	CallID int)
-- End Variable Declaration Section

-- Current Year Default Allocation Process assigned the election
INSERT INTO @tblFlexCredits (PersonsID, EmployersID, NextYearFlag, CallID)
SELECT	DISTINCT PersonsID, pc.EmployersID, 0, 0
FROM	PersonCoverage pc
	INNER JOIN Products p ON pc.ProductsID = p.ProductsID
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
WHERE	pc.DataChangeDate > convert(varchar,getdate(),101)
	AND e.FlexCreditUsageFlag IN (2,3) 
	AND e.FlexUpdateFlag IN (1,2,3,6) 
	AND (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1)
	AND eeElectionTypeID = 12
	AND eeEventID IN (1,22,67)

INSERT INTO @tblFlexCredits (PersonsID, EmployersID, NextYearFlag, CallID)
SELECT	DISTINCT pc.PersonsID, pc.EmployersID, 0, 0
FROM	AppPersonCoverage pc
	INNER JOIN Products p ON pc.ProductsID = p.ProductsID
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
	LEFT OUTER JOIN @tblFlexCredits t ON pc.PersonsID = t.PersonsID
WHERE	pc.DataChangeDate > convert(varchar,getdate(),101)
	AND eeApprovalFlagID = 1
	AND e.FlexCreditUsageFlag IN (2,3) 
	AND e.FlexUpdateFlag IN (1,2,3,6) 
	AND (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1)
	AND eeElectionTypeID = 12
	AND eeEventID IN (1,22,67)

-- Next Year Default Allocation Process assigned the election for a new hire
INSERT INTO @tblFlexCredits (PersonsID, EmployersID, NextYearFlag, CallID)
SELECT	DISTINCT pc.PersonsID, pc.EmployersID, 1, 0
FROM	NextYearPersonCoverage pc
	INNER JOIN Persons per ON pc.PersonsID = per.PersonsID
	INNER JOIN (OEScheduleProducts OESP
		INNER JOIN OESchedules OES on OESP.OESchedulesID = OES.OESchedulesID
		INNER JOIN NextYearProducts p on OESP.ProductsID = p.ProductsID)
			ON per.eeClassID = OES.eeClassID 
			AND per.EmployersID = OES.EmployersID 
			AND per.EmployersLocationID = OES.EmployersLocationID
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
	INNER JOIN EmployersEvents ee ON pc.EmployersID = ee.EmployersID
WHERE	pc.DataChangeDate > convert(varchar,getdate(),101)
	AND ee.eeEventsID = 1
	AND p.IsAutomatic = 0
	AND dateadd(day,GracePeriod,per.HireDate) <= p.ProductPlanStartDate
	AND dateadd(day,GracePeriod,per.HireDate) >= OES.EndDate
	AND e.FlexCreditUsageFlag in (2,3) 
	AND (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1) 
	AND e.FlexUpdateFlag > 0 
	AND e.FlexSysProcessFlag = 2

-- Next Year Default Allocation Process assigned the election - not a new hire
INSERT INTO @tblFlexCredits (PersonsID, EmployersID, NextYearFlag, CallID)
SELECT	DISTINCT pc.PersonsID, pc.EmployersID, 1, 0
FROM	NextYearPersonCoverage pc
	INNER JOIN Persons per ON pc.PersonsID = per.PersonsID
	INNER JOIN (OEScheduleProducts OESP
		INNER JOIN OESchedules OES on OESP.OESchedulesID = OES.OESchedulesID
		INNER JOIN NextYearProducts p on OESP.ProductsID = p.ProductsID)
			ON per.eeClassID = OES.eeClassID 
			AND per.EmployersID = OES.EmployersID 
			AND per.EmployersLocationID = OES.EmployersLocationID
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
	INNER JOIN EmployersEvents ee ON pc.EmployersID = ee.EmployersID
	LEFT OUTER JOIN @tblFlexCredits t ON pc.PersonsID = t.PersonsID AND t.NextYearFlag = 1
WHERE	pc.DataChangeDate > convert(varchar,getdate(),101)
	AND t.PersonsID IS NULL
	AND e.FlexUpdateFlag IN (1,2,5,7) 
	AND (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1)

-- Automated Recalculation Process
INSERT INTO @tblFlexCredits (PersonsID, EmployersID, NextYearFlag, CallID)
SELECT	DISTINCT pc.PersonsID, pc.EmployersID, 0, 0
FROM	PersonCoverage pc
	INNER JOIN Products p ON pc.ProductsID = p.ProductsID
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
	LEFT OUTER JOIN @tblFlexCredits t ON pc.PersonsID = t.PersonsID AND t.NextYearFlag = 0
WHERE	pc.DataChangeDate > convert(varchar,getdate(),101)
	AND t.PersonsID IS Null
	AND e.FlexCreditUsageFlag > 1 
	AND e.FlexUpdateFlag > 0 
	AND e.FlexSysProcessFlag = 2
	AND (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1) 
	AND eeEventID = 56

INSERT INTO @tblFlexCredits (PersonsID, EmployersID, NextYearFlag, CallID)
SELECT	DISTINCT pc.PersonsID, pc.EmployersID, 0, 0
FROM	AppPersonCoverage pc
	INNER JOIN Products p ON pc.ProductsID = p.ProductsID
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
	LEFT OUTER JOIN @tblFlexCredits t ON pc.PersonsID = t.PersonsID AND t.NextYearFlag = 0
WHERE	pc.DataChangeDate > convert(varchar,getdate(),101)
	AND t.PersonsID IS Null
	AND e.FlexCreditUsageFlag > 1 
	AND e.FlexUpdateFlag > 0 
	AND e.FlexSysProcessFlag = 2
	AND (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1) 
	AND eeEventID = 56

INSERT INTO @tblFlexCredits (PersonsID, EmployersID, NextYearFlag, CallID)
SELECT	DISTINCT pc.PersonsID, pc.EmployersID, 1, 0
FROM	NextYearPersonCoverage pc
	INNER JOIN NextYearProducts p ON pc.ProductsID = p.ProductsID
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
	LEFT OUTER JOIN @tblFlexCredits t ON pc.PersonsID = t.PersonsID AND t.NextYearFlag = 1
WHERE	pc.DataChangeDate > convert(varchar,getdate(),101)
	AND t.PersonsID IS Null
	AND e.FlexCreditUsageFlag IN (2,3) 
	AND e.FlexUpdateFlag > 0 
	AND e.FlexSysProcessFlag = 2
	AND (p.EarnCreditsFlag = 1 OR p.AllocateCreditsFlag = 1) 
	AND eeEventID = 56

SELECT 	CallID, NextYearFlag, EmployersID, PersonsID
FROM 	@tblFlexCredits

