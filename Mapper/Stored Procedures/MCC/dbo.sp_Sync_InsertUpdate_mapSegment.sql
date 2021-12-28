CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapSegment
								(
	@mapSegmentID				int, 
	@mapTablesID				int, 
	@SegmentName				varchar(100), 
	@UsageType					char(1), 
	@MaxRepeat					int, 
	@JoinMapperID				tinyint, 
	@JoinProductBAFFCode		tinyint, 
	@JoinAdditionalInformation	tinyint, 
	@JoinLoopRepeatCount		tinyint
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


IF NOT EXISTS(SELECT * FROM mapSegment WHERE mapSegmentID = @mapSegmentID)
	BEGIN

		INSERT INTO [mapSegment](
			[mapSegmentID], 
			[mapTablesID], 
			[SegmentName], 
			[UsageType], 
			[MaxRepeat], 
			[JoinMapperID], 
			[JoinProductBAFFCode], 
			[JoinAdditionalInformation], 
			[JoinLoopRepeatCount]
			)
		VALUES(
			@mapSegmentID				,
			@mapTablesID				,
			@SegmentName				,
			@UsageType					,
			@MaxRepeat					,
			@JoinMapperID				,
			@JoinProductBAFFCode		,
			@JoinAdditionalInformation	,
			@JoinLoopRepeatCount
			)

	END

ELSE
	BEGIN
	
		--Update
		UPDATE	mapSegment
		SET		mapTablesID = @mapTablesID,
				SegmentName = @SegmentName,
				UsageType = @UsageType,
				MaxRepeat = @MaxRepeat,
				JoinMapperID = @JoinMapperID,
				JoinProductBAFFCode = @JoinProductBAFFCode,
				JoinAdditionalInformation = @JoinAdditionalInformation,
				JoinLoopRepeatCount = @JoinLoopRepeatCount
		WHERE	mapSegmentID = @mapSegmentID
		AND		(
					mapTablesID != @mapTablesID
				OR	SegmentName != @SegmentName
				OR	UsageType != @UsageType
				OR	MaxRepeat != @MaxRepeat
				OR	JoinMapperID != @JoinMapperID
				OR	JoinProductBAFFCode != @JoinProductBAFFCode
				OR	JoinAdditionalInformation != @JoinAdditionalInformation
				OR	JoinLoopRepeatCount != @JoinLoopRepeatCount
				)
		
	END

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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
