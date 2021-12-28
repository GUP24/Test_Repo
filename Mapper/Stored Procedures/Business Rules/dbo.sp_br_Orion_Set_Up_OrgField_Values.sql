CREATE PROCEDURE stage.sp_br_Orion_Set_Up_OrgField_Values
	(
		@intJobsID 	as int
	)

AS

/******************************************************************
Purpose :	This Proc will 

Inputs  :   JobID
		
Returns :   None

Authors	:	Thuy Bui			11/16/2006

History:	Richard W Collins	12/01/2006	TD #1710 (BAEDI) and ITG #45938
			Corrected Mapping for OrgField5 ClassID = 'PS' (Changed from M to L)
			
			Richard W Collins	02/12/2008	TD #2860 (BAEDI) and ITG #73224
			Updated Mapping for OrgField5 ClassID = 'PS' & 'PH'
			Added Department mapping for 400253, 400600
			
			Gopala				12/23/2008	TD #3311
			Updated Mapping for OrgField5 ClassID = 'GH', Added Department = 71
			
			Gopala				09/10/2009	TD #3583
			Updated Mapping for OrgField5 ClassID = 'GH', 'GP', 'CH'

Notes:		

Sample:

exec 	sp_br_Orion_Set_Up_OrgField_Values	@intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


UPDATE	E
SET		[OrgField2ID] = 'NE'
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		[OrgField2ID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	

UPDATE	E
SET		[OrgField3ID] = 'N'
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		[OrgField3ID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END
	

UPDATE	E
SET		[OrgField4ID] = 'N'
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		[OrgField4ID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END
	

UPDATE	E
SET		[OrgField5ID] = NULL
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END
	

UPDATE	E
SET		[OrgField5ID] = 
			CASE 
				WHEN E.[ClassID] = 'GC' THEN 'A'
				WHEN E.[ClassID] = 'GE' THEN 'B'
				WHEN E.[ClassID] = 'GS' THEN 'C'
				WHEN E.[ClassID] = 'GR' THEN 'N'
				ELSE NULL
			END
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID


UPDATE	E
SET		[OrgField5ID] = 
			CASE 
				WHEN E.[ClassID] = 'GH' THEN 
					CASE 
						WHEN E.[Department] IN ('041', '000041', '051', '000051', '061', '000061', '070', '000070', '71') THEN 'D'
						WHEN E.[Department] IN ('010', '000010', '011', '000011', '020', '000020', '030', '000030', '031', '000031', '032', '000032', '033', '000033', '034') THEN 'E'
						ELSE NULL
					END
				ELSE NULL
			END
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		[OrgField5ID] IS NULL


UPDATE	E
SET		[OrgField5ID] = 
			CASE 
				WHEN E.[ClassID] = 'GP' THEN 
					CASE 
						WHEN E.[Department] IN ('010', '000010', '011', '000011', '020', '000020', '030', '000030', '031', '000031', '032', '000032', '033', '000033', '034') THEN 'E'
						ELSE NULL
					END
				ELSE NULL
			END
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		[OrgField5ID] IS NULL


UPDATE	E
SET		[OrgField5ID] = 
			CASE 
				WHEN E.[ClassID] = 'CS' THEN 
					CASE 
						WHEN E.[Department] IN ('040', '000040', '060', '000060') THEN 'F'
						WHEN E.[Department] IN ('010', '000010', '011', '000011', '020', '000020', '030', '000030', '031', '000031', '032', '000032', '033', '000033') THEN 'H'
						ELSE NULL
					END
				WHEN E.[ClassID] = 'CH' THEN 
					CASE 
						WHEN E.[Department] IN ('061', '000061', '41', '041') THEN 'G'
						WHEN E.[Department] IN ('010', '000010', '011', '000011', '020', '000020', '030', '000030', '031', '000031', '032', '000032', '033', '000033', '034') THEN 'I'
						ELSE NULL
					END
				WHEN E.[ClassID] = 'PE' THEN 
					CASE 
						WHEN E.[Department] IN ('400', '000400', '000500', '500', '000575', '575', '000600', '600', '100500', '100575', '200500', '200575', '300500', '300575', '400500', '400575', '500600', '700500', '700600', '800500', '900600') THEN 'J'
						ELSE NULL
					END
				WHEN E.[ClassID] = 'PS' THEN 
					CASE 
						WHEN E.[Department] IN ('400', '000400', '000500', '500', '000575', '575', '000600', '600', '100500', '100575', '200500', '200575', '300500', '300575', '400500', '400575', '500600', '700500', '700600', '800500', '900600') THEN 'J'
						WHEN E.[Department] IN ('000110', '130', '000130', '140', '000140', '000210', '000220', '000230', '240', '000240', '250', '000250', '251', '000251', '252', '000252', '253', '000253', '254', '000254', '255', '000255', '256', '000256', '257', '000257', '258', '000258', '260', '000260', '000300', '303', '000303', '000540', '550', '000550', '100110', '100210', '100220', '100230', '100240', '100250', '100260', '100300', '100540', '100550', '200110', '200210', '200220', '200230', '200240', '200250', '200300', '200540', '200550', '300110', '300210', '300220', '300230', '300240', '300250', '300300', '300540', '300550', '400110', '400210', '400220', '400230', '400240', '400250', '400253','400260', '400300', '400540', '400550', '400600', '500220', '500240', '500540', '600230', '600260', '600550', '800230', '800250', '900250', '900550') THEN 'L'
						ELSE NULL
					END
				WHEN E.[ClassID] = 'PH' THEN 
					CASE 
						WHEN E.[Department] IN ('400', '000400', '000500', '500', '000575', '575', '000600', '600', '100500', '100575', '200500', '200575', '300500', '300575', '400500', '400575', '500600', '700500', '700600', '800500', '900600') THEN 'K'
						WHEN E.[Department] IN ('000110', '130', '000130', '140', '000140', '000210', '000220', '000230', '240', '000240', '250', '000250', '251', '000251', '252', '000252', '253', '000253', '254', '000254', '255', '000255', '256', '000256', '257', '000257', '258', '000258', '260', '000260', '000300', '303', '000303', '000540', '550', '000550', '100110', '100210', '100220', '100230', '100240', '100250', '100260', '100300', '100540', '100550', '200110', '200210', '200220', '200230', '200240', '200250', '200300', '200540', '200550', '300110', '300210', '300220', '300230', '300240', '300250', '300300', '300540', '300550', '400110', '400210', '400220', '400230', '400240', '400250', '400253','400260', '400300', '400540', '400550', '400600', '500220', '500240', '500540', '600230', '600260', '600550', '800230', '800250', '900250', '900550') THEN 'M'
						ELSE NULL
					END
				ELSE NULL
			END
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		[OrgField5ID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END
	

UPDATE	E
SET		[OrgField9ID] = C.[OrgField9IDValue]
FROM	BAFFInEmployees AS E
		INNER JOIN carOrionOrgField9ID AS C	ON	C.[ClassBAFFCode]		=	E.[ClassID]
											AND	C.[PayCycleBAFFCode]	=	E.[PayCycleID]
WHERE	[mapJobsID] = @intJobsID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
	

RETURN


ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem set up OrgField2ID'
			WHEN 2 THEN 'Error There was a Problem set up OrgField3ID'
			WHEN 3 THEN 'Error There was a Problem set up OrgField4ID'
			WHEN 4 THEN 'Error There was a Problem initialize OrgField5ID'
			WHEN 5 THEN 'Error There was a Problem set up OrgField5ID'
			WHEN 6 THEN 'Error There was a Problem set up OrgField9ID'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



go
dba.stagetodbo
go
