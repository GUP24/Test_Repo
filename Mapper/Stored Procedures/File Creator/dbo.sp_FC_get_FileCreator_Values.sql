CREATE PROCEDURE stage.sp_FC_get_FileCreator_Values
								(
								@intJobsID 			as int,
								@intFileFormatsID	as int,
								@intFileCreatorID	as int,
								@intUseStandard		as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		

History:	Richard W Collins		Modified	5/17/2005
			Per TD #3948, added code to filter out FileCreator steps 
			which are not Active.
			
			Richard W Collins		Modified	10/08/2007
			TD #2554 (BAEDI) and ITG #65435
			Updated SQL in IF EXISTS clause to properly Idenitfy FileCreator based on JobsID
			to ensure we do not pickup an unrelated job's FileCreator step inadvertently

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_FC_get_FileCreator_Values 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


IF EXISTS (
  				SELECT	mapFileCreatorID
				FROM	mapFileCreator FC
						INNER JOIN mapFileCreatorStandard FCS ON FC.mapFileCreatorStandardID = FCS.mapFileCreatorStandardID
						INNER JOIN mapFileCreatorCustom   FCC ON FCS.mapFileCreatorCustomID = FCC.mapFileCreatorCustomID
				WHERE	mapFileCreatorID = @intFileCreatorID
				-- TD #2554
				AND		FC.mapJobsID = @intJobsID
			)
	BEGIN
	
	
		
		--This will handle the 834 Table
		SELECT 	ISNULL(TAB.TableName,'') AS TableName,
				ISNULL(FLDF.FieldName,'') AS FieldName,
				ISNULL(FLDF.Length,0) AS Length,
				ISNULL(FLDF.PositionStart,0) AS PositionStart,
				ISNULL(FLDF.Justification,'N') AS Justification,
				ISNULL(MFC.mapFileTypesID,0) AS mapFileTypesID,
				MFC.ChapterNames,
				MFC.PrintHeader,
				MFC.mapDelimTypesID,
				DELIM.DelimChars,
				DELIM.ASCIIDelimChars,
				MFC.EOLDelimTypesID,
				EOLDEL.DelimChars as EOLDelimChars,
				EOLDEL.ASCIIDelimChars AS EOLASCIIDelimChars,
				ISNULL(FLDF.HeaderName,ISNULL(FLDF.FieldName,'')) as HeaderName,
				convert(bit,isnull(FLDF.mapPrimaryKey,0)) as mapPrimaryKey,
				FLDF.mapRequiredID,
				FLDF.MinLength
		FROM	mapFileCreator MFC
				INNER JOIN mapJobsFileFormats JFF	ON MFC.mapJobsID = JFF.mapJobsID
				INNER JOIN mapFileFormats 	FILEF	ON FILEF.mapFileFormatsID = JFF.mapFileFormatsID 
				INNER JOIN mapFieldFormats 	FLDF 	ON FLDF.mapFileFormatsID = FILEF.mapFileFormatsID 
				INNER JOIN mapTables 		TAB 	ON TAB.mapTablesID = FLDF.mapTablesID 
				LEFT JOIN mapDelimTypes 	DELIM 	ON DELIM.mapDelimTypesID = MFC.mapDelimTypesID
				LEFT JOIN mapDelimTypes 	EOLDEL 	ON EOLDEL.mapDelimTypesID = MFC.eolDelimTypesID
		WHERE 	FLDF.FileActive = 1 
		AND 	FLDF.mapFileFormatsID = @intFileFormatsID
		AND 	MFC.mapJobsID = @intJobsID
		AND		(MFC.mapFileCreatorID = @intFileCreatorID or (Not Exists (Select * From mapFileCreator Where mapFileCreatorID = @intFileCreatorID) And MFC.BurstSP Is Not Null))
		AND		ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		ORDER BY FieldOrder

	END
ELSE
	BEGIN
		IF (@intUseStandard = 1)
			BEGIN

			SELECT 	ISNULL(TAB.TableName,'') AS TableName,
					ISNULL(FLDF.FieldName,'') AS FieldName,
					ISNULL(FLDF.Length,0) AS Length,
					ISNULL(FLDF.PositionStart,0) AS PositionStart,
					ISNULL(FLDF.Justification,'N') AS Justification,
					ISNULL(MFC.mapFileTypesID,0) AS mapFileTypesID,
					FCSD.ChapterNames,
					MFC.PrintHeader,
					MFC.mapDelimTypesID,
					DELIM.DelimChars,
					DELIM.ASCIIDelimChars,
					MFC.EOLDelimTypesID,
					EOLDEL.DelimChars as EOLDelimChars,
					EOLDEL.ASCIIDelimChars AS EOLASCIIDelimChars,
					ISNULL(FLDF.HeaderName,ISNULL(FLDF.FieldName,'')) as HeaderName,
					convert(bit,isnull(FLDF.mapPrimaryKey,0)) as mapPrimaryKey,
					FLDF.mapRequiredID,
					FLDF.MinLength
			FROM	mapFileCreator MFC
					INNER JOIN mapFileCreatorStandard	FCS 	ON MFC.mapFileCreatorStandardID = FCS.mapFileCreatorStandardID
					INNER JOIN mapFileCreatorStandardDetail	FCSD 	ON FCS.mapFileCreatorStandardID = FCSD.mapFileCreatorStandardID
					INNER JOIN mapFileFormats 	FILEF	ON FILEF.mapFileFormatsID = FCSD.mapFileFormatsID 
					INNER JOIN mapFieldFormats 	FLDF 	ON FLDF.mapFileFormatsID = FILEF.mapFileFormatsID 
					INNER JOIN mapTables 		TAB 	ON TAB.mapTablesID = FLDF.mapTablesID 
					LEFT JOIN mapDelimTypes 	DELIM 	ON DELIM.mapDelimTypesID = MFC.mapDelimTypesID
					LEFT JOIN mapDelimTypes 	EOLDEL 	ON EOLDEL.mapDelimTypesID = MFC.eolDelimTypesID
			WHERE 	FLDF.FileActive = 1 
			AND 	FLDF.mapFileFormatsID = @intFileFormatsID
			AND 	MFC.mapJobsID = @intJobsID
			AND 	(FCSD.mapFileCreatorStandardDetailID = @intFileCreatorID   or (Not Exists (Select * From mapFileCreator Where mapFileCreatorID = @intFileCreatorID) And MFC.BurstSP Is Not Null))
			AND		ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
			ORDER BY FieldOrder

			END
		ELSE
			BEGIN

			SELECT 	ISNULL(TAB.TableName,'') AS TableName,
					ISNULL(FLDF.FieldName,'') AS FieldName,
					ISNULL(FLDF.Length,0) AS Length,
					ISNULL(FLDF.PositionStart,0) AS PositionStart,
					ISNULL(FLDF.Justification,'N') AS Justification,
					ISNULL(MFC.mapFileTypesID,0) AS mapFileTypesID,
					MFC.ChapterNames,
					MFC.PrintHeader,
					MFC.mapDelimTypesID,
					DELIM.DelimChars,
					DELIM.ASCIIDelimChars,
					MFC.EOLDelimTypesID,
					EOLDEL.DelimChars as EOLDelimChars,
					EOLDEL.ASCIIDelimChars AS EOLASCIIDelimChars,
					ISNULL(FLDF.HeaderName,ISNULL(FLDF.FieldName,'')) as HeaderName,
					convert(bit,isnull(FLDF.mapPrimaryKey,0)) as mapPrimaryKey,
					FLDF.mapRequiredID,
					FLDF.MinLength
			FROM 	mapTables TAB 
					INNER JOIN mapFieldFormats FLDF ON TAB.mapTablesID = FLDF.mapTablesID 
					INNER JOIN mapFileFormats FILEF ON FILEF.mapFileFormatsID = FLDF.mapFileFormatsID 
					INNER JOIN mapFileCreator MFC ON MFC.mapFileFormatsID = FILEF.mapFileFormatsID 
					LEFT JOIN mapDelimTypes DELIM ON DELIM.mapDelimTypesID = MFC.mapDelimTypesID
					LEFT JOIN mapDelimTypes 	EOLDEL 	ON EOLDEL.mapDelimTypesID = MFC.eolDelimTypesID
			WHERE 	FLDF.FileActive = 1 
			AND 	FLDF.mapFileFormatsID = @intFileFormatsID
			AND 	MFC.mapJobsID = @intJobsID
			AND		(MFC.mapFileCreatorID = @intFileCreatorID or (Not Exists (Select * From mapFileCreator Where mapFileCreatorID = @intFileCreatorID) And MFC.BurstSP Is Not Null))
			AND		ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
			ORDER BY FieldOrder

			END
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
			WHEN 1 THEN 'Error There was a Problem Getting the FileCreator Information'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
