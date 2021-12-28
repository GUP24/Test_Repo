CREATE PROCEDURE stage.sp_dp_GetDataMoverCommandSteps
								(
									@varDataProcessorCommand	as varchar(255),
									@intJobsID					as int = -1
								)


AS


/******************************************************************
Purpose :	This Procedure will return the mapDataProcessor Command records for a given JobType
			
Inputs  :   @intDataProcessorProgramID - Data Processor Program ID
					
Returns :   

Authors	:	Richard W Collins		02/24/2006

History:	Richard W Collins		02/06/2008
			Added coding for SSIS Server
			
			Richard W Collins		06/12/2008
			Added coding for DeletionFlag
			
			Richard W Collins		01/29/2009
			Added coding for support of DataMoverOverrides
			
Notes:		

Sample:


DECLARE 	@varDataProcessorCommand		varchar(255)
SET			@varDataProcessorCommand		=	'camTables'

exec 		sp_dp_GetDataMoverCommandSteps	@varDataProcessorCommand

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE @varStartUp				varchar(250)
DECLARE @varSQL					varchar(1000)
DECLARE @varSPName				varchar(500)

DECLARE		@intTestMode						int
DECLARE		@intNextYearMode					int
DECLARE		@intTrackChanges					int
DECLARE		@intAuditMode						int
DECLARE		@intLoadLogID						int

/*
DECLARE 	@varDataProcessorCommand		varchar(255)
SET			@varDataProcessorCommand		=	'camTables'
	
*/

SET NOCOUNT ON

IF(@intJobsID = -1)
BEGIN

	SELECT	
			DestTableName,
			SourceTableName,
			SourceFromClauseID,
			SourceWhereClauseID,
			mapDataMoverID,
			SourceEnvironment,
			UseDTS,
			PackageName,
			DeletionFlag
	FROM	mapDataMover mdm
	WHERE	DataProcessorCommand = @varDataProcessorCommand
	AND		Active = 1
	ORDER BY 
		ProcessOrder ASC
END
ELSE
BEGIN

	SELECT 
		mdm.DestTableName,
		mdm.SourceTableName,
		ISNULL(mdmo.mapDMFromClauseID,mdm.SourceFromClauseID) as SourceFromClauseID,
		ISNULL(mdmo.mapDMWhereClauseID,mdm.SourceWhereClauseID) as SourceWhereClauseID,
		mdm.mapDataMoverID,
		mdm.SourceEnvironment,
		mdm.UseDTS,
		mdm.PackageName,
		mdm.DeletionFlag
	FROM mapJobs mj
		INNER JOIN mapDataProcessorProgram mdpp 
			ON 	mdpp.mapJobsTypeID 					=	mj.mapJobsTypeID
		INNER JOIN mapDataProcessor mdp
			ON 	mdp.mapDataProcessorProgramID 		= 	mdpp.mapDataProcessorProgramID
			AND mdp.DataProcessorCommand 			= 	@varDataProcessorCommand
		INNER JOIN mapDataMover mdm
			ON 	mdm.DataProcessorCommand 			= 	mdp.DataProcessorCommand
		LEFT JOIN mapJobsDataMoverOverrides mjdmo
			ON 	mjdmo.mapJobsID 					= 	mj.mapJobsID
			AND	mjdmo.Active						=	1
		LEFT JOIN mapDataMoverOverrides mdmo
			ON 	mdmo.mapDataMoverID 				= 	mdm.mapDataMoverID
			AND mdmo.mapDataMoverOverrideGroupID 	= 	mjdmo.mapDataMoverOverrideGroupID
	WHERE 	mj.mapjobsid = @intJobsID
	AND 	ISNULL(mdmo.BlockDataMover,0) = 0
	AND		mdm.Active = 1
	ORDER BY 
			mdm.ProcessOrder ASC	

END

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END	

	


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem querying the mapDataMover table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
