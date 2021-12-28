CREATE PROCEDURE [Stage].[sp_834_CopyREF]
								(
								@intJobsID 			int,
								@intLoopID			int,
								@intSegmentID		int,
								@varREF01			varchar(30),
								@varREF02			varchar(30),
								@varNewREF02					varchar(30),
								@varNewAdditionalInformation  	varchar(30),
								@intProcessOrder	int
								)


AS


/******************************************************************
Purpose :	This Proc will duplicate REF Records and update the REF02 based on the following matches
			
			- JobsID
			- LoopID
			- SegmentID
			- REF01
			- REF02
			
			The REF02 will be updated to the value passed in @varNewREF02 and the process order updated to the value
			passed in @intProcessOrder
			
Inputs  :   JobID
			LoopID
			SegmentID
			REF01 - Value to find
			REF02 - Value to copy from 
		
Returns :   None

Authors	:	Richard W Collins		10/07/2005

History:	Richard W Collins		10/31/2005
			Per TD #384 - Added code to update new REF with Additional Information value.

Notes:		

Sample:

DECLARE		@intJobsID			int
DECLARE		@intLoopID			int
DECLARE		@intSegmentID		int
DECLARE		@varREF01			varchar(30)
DECLARE		@varREF02			varchar(30)
DECLARE		@varNewREF02		varchar(30)
DECLARE		@intProcessOrder	int


exec 	sp_834_CopyREF @intJobsID,	@intLoopID,	@intSegmentID,	@varREF01,	@varREF02,	@varNewREF02

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@varDate			varchar(30)
DECLARE	@varTime			varchar(30)
DECLARE	@varTestMode		varchar(5)

DECLARE	@intValidSegment	int
DECLARE	@varTimeCode		varchar(15)

/*

DECLARE		@intJobsID			int
DECLARE		@intLoopID			int
DECLARE		@intSegmentID		int
DECLARE		@varREF01			varchar(30)
DECLARE		@varREF02			varchar(30)
DECLARE		@varNewREF02		varchar(30)
DECLARE		@intProcessOrder	int

SET			@intJobsID			= xx
SET			@intLoopID			= 8
SET			@intSegmentID		= 10
DECLARE		@varREF01			= 'ZZ'
DECLARE		@varREF02			= 'OldValue'
DECLARE		@varNewREF02		= 'NewValue'
DECLARE		@intProcessOrder	= 2


*/

	INSERT	INTO DataOut834REF
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[mapLoopID],
		[mapSegmentID],
		[mapDMTableID],
		[SegmentRepeatCount],
		[IsaRecordID],
		[GsRecordID],
		[StRecordID],
		[ParentRecordID],
		[REF01_Reference_Ident_Qual],
		[REF02_Reference_Ident],
		[REF03_Description],
		[REF04_Reference_Identifier],
		[AdditionalInformation],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]

	)
	(
	SELECT
	
		[mapEmployersID],
		[mapJobsID],                                                  
		[mapFileLoadLogID],
		--RecordID,        
		[PersonsID],       
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[mapLoopID],
		[mapSegmentID],
		[mapDMTableID],
		[SegmentRepeatCount],
		[IsaRecordID],
		[GsRecordID],
		[StRecordID],
		[ParentRecordID],
		[REF01_Reference_Ident_Qual],
		@varNewREF02,
		[REF03_Description],
		[REF04_Reference_Identifier],
		@varNewAdditionalInformation,
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		@intProcessOrder,
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
	
	FROM	DataOut834REF
	WHERE	[mapJobsID] = @intJobsID
	AND		[mapLoopID] = @intLoopID
	AND		[mapSegmentID] = @intSegmentID
	AND		[REF01_Reference_Ident_Qual]= @varREF01
	AND		[REF02_Reference_Ident] = @varREF02
	)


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
			WHEN 1 THEN 'Error There was adding a new REF record'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

