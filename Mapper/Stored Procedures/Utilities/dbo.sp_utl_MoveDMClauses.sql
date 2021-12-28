CREATE PROCEDURE stage.sp_utl_MoveDMClauses
								(
								@varDMClauses 			as varchar(1000) ,
								@varServer 	as varchar(1000) = 'CAESSQLNNNH124',
								@varDB		as varchar(1000) = 'MAPPER_50'
								)

AS


/******************************************************************
Purpose :	This Proc will generate SQL to move DMClauses

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		Created		04/06/2006

History:	Gopala					Modified	11/05/2007	Modified to use the new production server
															CAESSQLNNNH124

Notes:		

Sample:

DECLARE		@varDMClauses		varchar(1000)
DECLARE		@varServer			varchar(1000)

SET			@varDMClauses 		=	454,456, etc..
SET			@varServer			=	'CAESSQLNNNH124'

exec 	sp_utl_MoveDMClauses 	@varDMClauses, 
								@varServer						



*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varSQL 		varchar(6000)

/********************************************
DECLARE		@varDMClauses	varchar(1000)
DECLARE		@varServer		varchar(1000)
DECLARE		@varDB			varchar(1000)

SET			@varDMClauses 	=	xx
SET			@varServer		=	xx
SET			@varDB			=	xx
*********************************************/

/************************************************
	mapJobsPrefs 
************************************************/
SET @varSQL = 'Insert Into mapDMClause 
				SELECT * From [' + @varServer + '].[' + @varDB + '].[dbo].[mapDMClause]
				WHERE mapDMClauseID in (' + @varDMClauses + ') '
				
PRINT	@varSQL		


		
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
			
			WHEN 1 THEN 'Error Generating SQL'
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
