if exists (select * from sysobjects where id = object_id(N'[dbo].[task_DependentCoverageProductOption]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_DependentCoverageProductOption]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.task_DependentCoverageProductOption

AS

/******************************************************************
Purpose :	We need to identify what Product / Option the Dependent Coverage Record has 
if the Dependents coverage has terminated, and the employee changes Options.
--Causing incorrect reporting on interfaces

This sp will be scheduled to run nightly, to keep table in synch with DependentCoverage
and PersonCoverage table, as interim solution, until complete solution is implemented. 


Authors	:	Karen Beke     	10/16/2003
		Carlis Knight	05/17/2005
History:	

Notes:		

Sample:

*******************************************************************/
SET NOCOUNT ON

-- Begin variable declaration section
DECLARE @dtFromDate smalldatetime
-- End variable declaration section        

-- Begin variable initilization section
SET @dtFromDate = dateadd(day, -1, getdate())
-- End variable initilization section

-- Add new DCPO records 
INSERT INTO DependentCoverageProductOption(DependentsID, DependentCoveragesID, ProductsID, OptionsID, CoverageEndDate, 
	DepCovDataChangeDate, DataChangeDate)
SELECT 	dc.DependentsID, dc.DependentCoveragesID, pc.ProductsID, pc.OptionsID, dc.CoverageEndDate, 
	dc.DataChangeDate, getdate()
FROM	DependentCoverage dc 
	INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID
	LEFT OUTER JOIN DependentCoverageProductOption dcpo ON dc.DependentCoveragesID = dcpo.DependentCoveragesID
WHERE	dcpo.DependentCoveragesID IS NULL

-- If DC.DCD or PC.DCD btn dates 
SELECT 	dc.DependentCoveragesID, dc.CoverageEndDate, dcpo.CoverageEndDate AS DCPOEndDate
FROM 	DependentCoverage dc 
	INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID
    	INNER JOIN DependentCoverageProductOption dcpo ON dc.DependentCoveragesID = dcpo.DependentCoveragesID
WHERE 	(datediff(day, @dtFromDate, dc.DataChangeDate) >= 0 
		AND datediff(day, getdate(), dc.DataChangeDate) <= 0)
    	OR (datediff(day, @dtFromDate, pc.DataChangeDate) >= 0 
		AND datediff(day, getdate(), pc.DataChangeDate) <= 0)

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

