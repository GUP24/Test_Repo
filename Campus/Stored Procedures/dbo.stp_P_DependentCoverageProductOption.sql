if exists (select * from sysobjects WHERE id = object_id(N'[dbo].[stp_P_DependentCoverageProductOption]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_DependentCoverageProductOption]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_P_DependentCoverageProductOption
	@intDependentCoveragesID int, 
	@dtCoverageEndDate smalldatetime, 
	@dtDCPOEndDate smalldatetime
AS

/******************************************************************
Purpose :	We need to identify what Product / Option the Dependent Coverage Record has 
if the Dependents coverage has terminated, and the employee changes Options.
--Causing incorrect reporting on interfaces

This sp will be scheduled to run nightly, to keep table in synch with DependentCoverage
and PersonCoverage table, as interim solution, until complete solution is implemented. 


Authors	:	Karen Beke     10/16/2003

History:	

Notes:		

Sample:

insert into DependentCoverageProductOption (DependentsID, DependentCoveragesID, ProductsID, OptionsID, CoverageEndDate, DepCovDataChangeDate, DataChangeDate)
*******************************************************************/
SET NOCOUNT ON

-- if DC.CED IS Not Null and DCPO.CED IS Null, UPDATE DCPO.CED = DC.CED
If @dtCoverageEndDate IS Not Null AND @dtDCPOEndDate IS Null
	UPDATE 	dcpo
	SET 	CoverageEndDate = dc.CoverageEndDate, 
		DepCovDataChangeDate = dc.DataChangeDate, 
		DataChangeDate = getdate()
	FROM 	DependentCoverage dc 
		INNER JOIN DependentCoverageProductOption dcpo ON dc.DependentCoveragesID = dcpo.DependentCoveragesID
	WHERE 	dcpo.DependentCoveragesID = @intDependentCoveragesID
-- if DC.CED IS Null and DCPO.CED IS Not Null, UPDATE DCPO.CED = null, check products & options are correct
Else If @dtCoverageEndDate IS Null AND @dtDCPOEndDate IS Not Null
	UPDATE 	dcpo
	SET 	CoverageEndDate = dc.CoverageEndDate, 
		ProductsID = pc.ProductsID, 
		OptionsID = pc.OptionsID, 
		DepCovDataChangeDate = dc.DataChangeDate, 
		DataChangeDate = getdate()
	FROM 	DependentCoverage dc 
		INNER JOIN DependentCoverageProductOption dcpo ON dc.DependentCoveragesID = dcpo.DependentCoveragesID
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID
	WHERE 	dcpo.DependentCoveragesID = @intDependentCoveragesID
-- if DC.CED IS Null, check that products & optoins are correct
Else If @dtCoverageEndDate IS Null AND @dtDCPOEndDate IS Null
	UPDATE 	dcpo
	SET 	ProductsID = pc.ProductsID , 
		OptionsID = pc.OptionsID, 
		DepCovDataChangeDate = dc.DataChangeDate, 
		DataChangeDate = getdate()
	FROM 	DependentCoverage dc 
		INNER JOIN DependentCoverageProductOption dcpo ON dc.DependentCoveragesID = dcpo.DependentCoveragesID
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID
	WHERE 	dcpo.DependentCoveragesID = @intDependentCoveragesID
		AND (dcpo.ProductsID != pc.ProductsID OR dcpo.OptionsID != pc.OptionsID)
-- if DC.CED IS Not Null and DCPO.CED IS Not Null AND DC.CED <> DCPO.CED ... what would this indicate?
Else If @dtCoverageEndDate IS Not Null AND @dtDCPOEndDate IS Not Null AND @dtCoverageEndDate != @dtDCPOEndDate
	UPDATE 	dcpo
	SET 	CoverageEndDate = dc.CoverageEndDate, 
		DepCovDataChangeDate = dc.DataChangeDate, 
		DataChangeDate = getdate()
	FROM 	DependentCoverage dc 
		INNER JOIN DependentCoverageProductOption dcpo ON dc.DependentCoveragesID = dcpo.DependentCoveragesID
	WHERE 	dcpo.DependentCoveragesID = @intDependentCoveragesID

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


