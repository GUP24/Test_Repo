CREATE PROCEDURE stage.sp_get_BAFF_Coverage_Standard_Tables
								(
								@intEmployersID 		as int, 
								@intJobsID 				as int,
								@intFileLoadLogID		as int,
								@varLSPrefix			as varchar(500),
								@intNextYearMode		as int,
								@intCampusEmployersID	as int,
								@intIncludePendingApp	as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will extract the Common Tables for BAFF

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Christopher Richards		$Date
		
		Thuy Bui			08/28/2003		Modified
		Added logic for ConsolidatePayroll
		We now can send data according to dates set up in the payroll 
		table
		
		Nathan Johnson			03/17/2005		Modified
		Changed the Consolidation SP's to use the @intJobsID parameter, 
		for Concurrency.

Notes:		

Sample:

exec 	sp_get_BAFF_Coverage_Standard_Tables	54, 211, -1, '[192.168.2.26].[V45_Campus_Mapper_Test].[dbo].', 0, 6
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varReturn		varchar(50)
DECLARE	@dteForSP 		datetime
DECLARE	@varSQL			varchar(2000)
DECLARE	@varDirection	varchar(50)

/*							
DECLARE	@intEmployersID 		int,
		@intJobsID 				int,
		@intFileLoadLogID		int,
		@varLSPrefix			varchar(500),
		@intNextYearMode		int,
		@intCampusEmployersID	int

SELECT	@intEmployersID 		= 54,
		@intJobsID 				= 211,
		@intFileLoadLogID 		= -1,
		@varLSPrefix 			= '[192.168.2.26].[V45_Campus_Mapper_Test].[dbo].',
		@intNextYearMode 		= 0,
		@intCampusEmployersID 	= 6
*/

--See what date we should be using for the consolidation
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusMonth', @varReturn OUTPUT

IF	@varReturn IS NOT NULL
	BEGIN
		IF	ISNUMERIC(@varReturn) = 1 
			SET	@dteForSP = DATEADD(m,CAST(@varReturn as int),GetDate())
		ELSE
			BEGIN
				SET		@intError = 2
				GOTO 	ERRORHANDLER
			END
	END
ELSE
	BEGIN
		exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusDay', @varReturn OUTPUT

		IF	@varReturn IS NOT NULL
			BEGIN
				IF	ISNUMERIC(@varReturn) = 1 
					SET	@dteForSP = DATEADD(d,CAST(@varReturn as int),GetDate())
				ELSE
					BEGIN
						SET		@intError = 2
						GOTO 	ERRORHANDLER
					END
			END
		ELSE
			BEGIN
				exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePayroll', @varReturn OUTPUT

				IF	@varReturn IS NOT NULL
					BEGIN
						IF	ISNUMERIC(@varReturn) = 1 
							SELECT	TOP 1 @dteForSP = CAL.[PayrollSnapDate]
							FROM  	camPayCalendar AS CAL
							 		INNER JOIN camPayCycle CYC ON CAL.[PayCycleID] = CYC.[PayCycleID]
							WHERE 	CYC.[EmployerKey] = @varReturn
							AND  	PayrollFeedDate <= GetDate()
							ORDER BY 
									PayrollFeedDate DESC

						ELSE
							BEGIN
								SET		@intError = 2
								GOTO 	ERRORHANDLER
							END
					END
				ELSE
					SET	@dteForSP = GetDate()
			END
	END

/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
-- EXEC sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intFileLoadLogID
-- EXEC sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intFileLoadLogID


/*************************************************************************
CONSOLIDATE CAMPUS TABLES
*************************************************************************/
/*************************************************************************
	CAMPUS CLONE TABLES
	Get the Consolidated Tables 

	** Get either the Consolidated Tables or the Normal Tables
		We put the Consolidate SP Next to the Pull to minimize risk
		of other processes stepping on each other
	--If NextYearMode = 2 then we use 1/1/NextYear
	--If NextYearMode = 1 then we pull NextYearTables
		
*************************************************************************/
/*************************************************************************
**************************************************************************
**************************************************************************
*************************************************************************/
-- *************   Consolidate PersonCoverage   ****************

IF @intNextYearMode = 0
	BEGIN
		IF	@intIncludePendingApp = 1
			SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar) + ', 1'
		ELSE
			SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar)
			
		EXEC (@varSQL)

		-- *************   Pull Data    ****************
		EXEC sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intFileLoadLogID

		-- *************   Consolidate DependentCoverage  ****************
		IF	@intIncludePendingApp = 1
			SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar) + ', 1'
		ELSE
			SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar)
			
		EXEC (@varSQL)

		-- *************   Pull Data    ****************
		EXEC sp_dt_Out_GetCampusConsolidatedDepCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intFileLoadLogID
	END
ELSE
	BEGIN
		--See if we are an inbound interface in NextYear - Wee need to Consolidate the Data for Current Year
		SELECT	@varDirection = UPPER(Direction)
		FROM	mapJobs
		WHERE	mapJobsID = @intJobsID

		IF	@varDirection = 'IN'
			BEGIN
				-- *************   Consolidate PersonCoverage  ****************
				SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar)
				EXEC (@varSQL)
				-- *************   Consolidate DependentCoverage  ****************
				SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar)
				EXEC (@varSQL)
			END

		EXEC sp_dt_Out_GetCampusNextYearPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intFileLoadLogID
		EXEC sp_dt_Out_GetCampusNextYearDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intFileLoadLogID
	END


--	Pending Records
-- EXEC sp_dt_Out_GetCampusPendingPerCovTableEmployerKey_Truncate					@intEmployersID, @intJobsID, @intFileLoadLogID, @intNextYearMode

--	Pending Records
-- EXEC sp_dt_Out_GetCampusPersonsLevelCoverageTableEmployerKey_Truncate			@intEmployersID, @intJobsID, @intFileLoadLogID, @intNextYearMode

-- *************   Pull Data    ****************
-- EXEC sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intFileLoadLogID

--Get the COBRA Information
-- EXEC sp_dt_Out_GetCampusCOBRATables		@intEmployersID, @intJobsID, @intFileLoadLogID, 1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Getting the BAFF Standard BAFF Tables'
			WHEN 2 THEN 'Error The number stored in the mapEmployerRegistry Table was not Numeric for ConsolidatePlusMonth or Day'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
