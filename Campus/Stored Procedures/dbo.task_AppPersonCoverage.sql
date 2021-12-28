if exists (select * from sysobjects where id = object_id(N'[dbo].[task_AppPersonCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_AppPersonCoverage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.task_AppPersonCoverage 

AS

/*******************************************************************************
FOR:		Move AppPersonCoverage records to PersonCoverage
CAMPUS VERSION: 6.6
DATE CREATED:	5/6/2005 - rewrote for new CampusTask version
AUTHOR: 	Carlis Knight

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
04/20/2004	yogesh		added the CoverageCostChangeDate clause also to the stored procedure
03/15/2005	Carlis Knight	Changed from cursor to temporary table
				and added logic for eeApprovalFlagID=3 opt outs.
********************************************************************************/

SET NOCOUNT ON

SELECT 	apc.AppPersonRecordID,apc.PersonsID,apc.ProductsID 
FROM 	AppPersonCoverage apc
	INNER JOIN Options o ON apc.OptionsID = o.OptionsID
	INNER JOIN Products p ON apc.ProductsID = p.ProductsID
	LEFT OUTER JOIN PersonCoverage pc ON apc.PersonsCoverageID = pc.PersonsCoverageID
		AND apc.PersonsID = pc.PersonsID AND apc.ProductsID = pc.ProductsID
	LEFT OUTER JOIN PremiumProcessingSchedule pps ON apc.EmployersID = pps.EmployersID
WHERE 	(eeApprovalFlagID = 1 
		-- Opt out premium processing records where no current coverage exists
		OR (	eeApprovalFlagID = 3 
			AND o.OptOutFlag = 1 
			AND p.PremiumProcessingOrder > 0
			AND pc.PersonsCoverageID IS NULL)
		-- Opt out premium processing records where current coverage paid through is current 
		-- and scheduled date for engine has been reached
		OR (	eeApprovalFlagID = 3 
			AND o.OptOutFlag = 1 
			AND p.PremiumProcessingOrder > 0
			AND pc.PaidThroughDate >= pps.CurrentPaidThroughDate
			AND DatePart(dd,getdate()) >= pps.ProcessDate)
			AND DatePart(mm,getdate()) <= DatePart(mm,pps.DataChangeDate))
	and apc.CoverageBeginDate <= getdate()  
	and apc.CoverageChangeDate <= getdate() 
	and apc.CoverageCostChangeDate <= getdate() 
ORDER BY SaveOrder asc

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

