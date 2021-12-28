CREATE PROCEDURE stage.sp_FC_get_ISA16SubElementSeperator
								(
								@intJobsID 	as int
								)

AS


/******************************************************************
Purpose :	This Proc will get the ISA16 Sub-element seperator for use in the 
			file creator object when scrubbing delimiters for 834 files

Inputs  :   JobID
		
Returns :   None

Authors	:	Richard W Collins			Created		06/07/2005

History:	

Notes:		

Sample:

DECLARE		@intJobsID	int

exec 		sp_FC_get_ISA16SubElementSeperator @intJobsID

*******************************************************************/

/*

DECLARE	@intJobsID		int
SET		@intJobsID 	=	xxx

*/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SET NOCOUNT ON


SELECT TOP 1 ISA16_Component_Elem_Sepera 
FROM	DataOut834ISA 
WHERE	mapJobsID = @intJobsID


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
			WHEN 1 THEN 'Error There was a Problem getting the ISA16 sub element delimiter'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
