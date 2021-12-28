CREATE PROCEDURE stage.sp_br_Advanced_Move_CYSalary_to_NYSalary
								(
								@intEmployersID 		as int, 
								@intJobsID				as int,
								@intInsertNySalaries	as int = 0,
								@intInsSalary1			as int = 1,
								@intInsSalary2			as int = 2,
								@intInsSalary3			as int = 3,
								@intInsSalary4			as int = 4,
								@intInsSalary5			as int = 5,
								@intInsSalary6			as int = 6,
								@intInsSalary7			as int = 7,
								@intUpdateSal1 			as int = 0,
								@intUpdateSal2 			as int = 0,
								@intUpdateSal3 			as int = 0,
								@intUpdateSal4 			as int = 0,
								@intUpdateSal5 			as int = 0,
								@intUpdateSal6 			as int = 0,
								@intUpdateSal7 			as int = 0,
								@intPrintSQLOnly  		as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will move PLIC Current Year Salary information (PersonSalaryValue) into 
			Next Year Salary table (NextYearSalaries).

Inputs  :   intEmployersID	- Employer ID
		
Returns :   None

Authors	:	Christopher Richards	11/25/2002

History:	Christopher Richards	11/25/2002		Created

			Richard W Collins		05/04/2005		Modified
			Added debug paramter intPrintSQLOnly

			Gopala					07/20/2008		Modified
			Removed Linked server logic and replaced it with mapExecuteStatements


Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 49
SET	@intJobsID = 12

EXEC	sp_br_Advanced_Move_CYSalary_to_NYSalary 	
			@intEmployersID, 
			@intJobsID,
			1,
			DEFAULT, 
			DEFAULT, 
			DEFAULT, 
			DEFAULT, 
			DEFAULT, 
			DEFAULT, 
			DEFAULT, 
			1,
			1,
			1,
			1,
			1,
			1,
			1,
			
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)

DECLARE @varLSPrefix	varchar(255)


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/

exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
	

-- Inser new records into Next Year Salary table
SET @vcSQL = 
	'
	EXEC ' + @varLSPrefix + 'map_Advanced_Move_CYSalary_to_NYSalary 
			' + CAST(@intEmployersID 		as varchar) + ', 
			' + CAST(@intInsertNySalaries	as varchar) + ',
			' + CAST(@intInsSalary1			as varchar) + ',
			' + CAST(@intInsSalary2			as varchar) + ',
			' + CAST(@intInsSalary3			as varchar) + ',
			' + CAST(@intInsSalary4			as varchar) + ',
			' + CAST(@intInsSalary5			as varchar) + ',
			' + CAST(@intInsSalary6			as varchar) + ',
			' + CAST(@intInsSalary7			as varchar) + ',
			' + CAST(@intUpdateSal1 		as varchar) + ',
			' + CAST(@intUpdateSal2 		as varchar) + ',
			' + CAST(@intUpdateSal3 		as varchar) + ',
			' + CAST(@intUpdateSal4 		as varchar) + ',
			' + CAST(@intUpdateSal5 		as varchar) + ',
			' + CAST(@intUpdateSal6 		as varchar) + ',
			' + CAST(@intUpdateSal7 		as varchar)



IF (@intPrintSQLOnly = 1)
BEGIN
	PRINT (@vcSQL)
	RETURN
END

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		7/20/2008 - Insert into mapExecuteStatements tables since 
		Linked Server no longer works.
*******************************************************************/
DECLARE @varServer	int

SELECT @varServer = J.[DestServerAddressID]
FROM mapJobs	AS J
WHERE	J.[mapJobsID] = @intJobsID

INSERT	INTO mapExecuteStatements
		(
		[mapEmployersID],
		[mapJobsID],
		[mapServerAddressesID],
		[ProcessOrder],
		[GroupID],
		[SQL],
		[Completed]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@varServer,                          			               	-- [mapServerAddressesID]
				-1,                                					           	-- [ProcessOrder]
				NULL,                                                      		-- [GroupID]
				@vcSQL,                                                         -- [SQL]
				0                                   			               	-- [Completed]
		)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error executing ' + @vcSQL
			WHEN 2 THEN 'Error writing mapExecute statements ' + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
