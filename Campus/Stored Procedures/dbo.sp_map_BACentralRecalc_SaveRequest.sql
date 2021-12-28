   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_map_BACentralRecalc_SaveRequest]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_map_BACentralRecalc_SaveRequest]
GO



CREATE PROCEDURE [dbo].[sp_map_BACentralRecalc_SaveRequest]
						(
						@intmccLoginID				as int,
						@intEmployersID				as int,
						@intPlanYear				as int,
						@intProductsID 				as int,
						@intOptionsID 				as int,
						@inteeCoverageLevelsID		as int,
						@intEmployersLocationID		as int,
						@inteeClassID				as int,
						@dteScheduleDate			as datetime,
						@intPriority				as int,
						@dteRequestedDate			as datetime,
						@intTotalElections			as int
						)


AS


/******************************************************************
Purpose :	This Proc will save to the BACentralRecalc table a new 
			request to schedule a recalculation
			
			
			
		
			

Inputs  :   EmployersID,
			JobID
		
Returns :   None

Authors	:	Richard W Collins		01/25/2007		ITG #

History:	
		
		
Notes:		

Sample:


DECLARE @intmccLoginID as int
DECLARE @intEmployersID as int
DECLARE @intPlanYear as int
DECLARE @intProductsID as int
DECLARE @intOptionsID as int
DECLARE @inteeCoverageLevelsID as int
DECLARE @intEmployersLocationID as int
DECLARE @inteeClassID as int
DECLARE @dteScheduleDate as datetime
DECLARE @intPriority as int
DECLARE @dteRequestedDate as datetime
DECLARE @intTotalElections as int

SET @intmccLoginID = xx
SET @intPlanYear = 1
SET	@intEmployersID = 72
SET	@intProductsID = 0
SET	@intOptionsID = 0
SET @inteeCoverageLevelsID = 0
SET @intEmployersLocationID = 0
SET @inteeClassID = 0
SET @dteScheduleDate = getdate()
SET @intPriority = 0
SET @dteRequestedDate = NULL
SET @intTotalElections = xx


EXEC 	sp_map_BACentralRecalc_SaveRequest  @intmccLoginID,
											@intEmployersID,
											@intProductsID,
											@intOptionsID,
											@inteeCoverageLevelsID,
											@intEmployersLocationID,
											@inteeClassID,
											@dteScheduleDate,
											@intPriority,
											@dteRequestedDate,
											@intTotalElections
										
											


*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL as varchar(8000)
/*

DECLARE @intmccLoginID as int
DECLARE @intEmployersID as int
DECLARE @intProductsID as int
DECLARE @intOptionsID as int
DECLARE @inteeCoverageLevelsID as int
DECLARE @intEmployersLocationID as int
DECLARE @inteeClassID as int
DECLARE @dteScheduleDate as datetime
DECLARE @intPriority as int
DECLARE @dteRequestedDate as datetime
DECLARE @intTotalElections as int

SET @intmccLoginID = xx
SET @intPlanYear = 1
SET	@intEmployersID = 72
SET	@intProductsID = 0
SET	@intOptionsID = 0
SET @inteeCoverageLevelsID = 0
SET @intEmployersLocationID = 0
SET @inteeClassID = 0
SET @dteScheduleDate = getdate()
SET @intPriority = 0
SET @dteRequestedDate = NULL
SET @intTotalElections = xx



*/


SET NOCOUNT ON


INSERT INTO BACentralRecalc
(
	ProcessFlag,
	mccLoginID,
	EmployersID,
	PlanYear,
	ProductsID,
	OptionsID,
	eeCoverageLevelsID,
	eeClassID,
	EmployersLocationID,
	ScheduleDate,
	StartDate,
	EndDate,
	Priority,
	RequestedDate,
	ApprovedBy,
	ApprovedDate,
	TotalElections
)
SELECT
	0,							-- ProcessFlag
	@intmccLoginID,				-- mccLoginID
	@intEmployersID,			-- EmployersID
	@intPlanYear,				-- PlanYear
	@intProductsID,				-- ProductsID
	@intOptionsID,				-- OptionsID
	@inteeCoverageLevelsID,		-- eeCoverageLevelsID
	@inteeClassID,				-- eeClassID
	@intEmployersLocationID,	-- EmployersLocationID
	@dteScheduleDate,			-- ScheduleDate
	NULL,						-- StartDate
	NULL,						-- EndDate	
	@intPriority,				-- Priority
	@dteRequestedDate,			-- RequestedDate
	NULL,						-- Approved By
	NULL,						-- ApprovedDate
	@intTotalElections			-- TotalElections
	
	
		

SET NOCOUNT OFF





GO

