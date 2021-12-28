CREATE PROCEDURE stage.sp_dp_CustomParameters
								(
									@varInterfaceName  		as varchar(255),
									@intCustomParameters	as int 	OUTPUT
								)


AS


/******************************************************************
Purpose :	This Procedure will return an integer based on whether or not a given stored procedure has 
			Custom Parameters defined in the mapDataProcessorParameters table or not.
			
Inputs  :   @varInterfaceName - Interface Stored procedure name listed in mapDataProcessorParameters
					
Returns :   @intCustomParameters - 	0 if no Custom Parameters are found.
									1 or greater The # of Custom Parameters found

Authors	:	Richard W Collins		2/24/2006

History:	
			
Notes:		

Sample:


DECLARE 	@varInterfaceName		varchar(255)
DECLARE 	@intCustomParameters	int

SET			@varInterfaceName		=	'xx'

 
exec 		sp_dp_CustomParameters	@varInterfaceName, @intCustomParameters OUTPUT

print  		@intCustomParameters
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
	DECLARE 	@varInterfaceName		varchar(255)
	DECLARE 	@intCustomParameters	int

	SET			@varInterfaceName		=	'xx'
	
*/

SET NOCOUNT ON

SET	@intCustomParameters = 0

if exists (SELECT Count(*) FROM mapDataProcessorParameters WHERE DataProcessorCommand = @varInterfaceName)
	BEGIN
		SELECT 	@intCustomParameters = Count(*)
		FROM	mapDataProcessorParameters
		WHERE	DataProcessorCommand = @varInterfaceName
	END
ELSE
	SET	@intCustomParameters = 0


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
			WHEN 1 THEN 'Error There was a Problem querying the mapDataProcessorParameters table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
