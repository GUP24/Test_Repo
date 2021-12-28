CREATE PROCEDURE stage.sp_Merge_br_Fix_Duplicate_UserName_Campus
	(
		@intJobsID 	as int,
		@bPrintOnly	as bit = 0
	)


AS

/******************************************************************
Purpose :   This stored procedure is a business rule to detect and
			fix duplicate usernames. This SP compares the usernames
			with existing usernames in Campus.
			

Inputs  :   @intJobsID
			@bPrintOnly
		
Returns :   None

Authors	:	Gopala								08/20/2009		TD #3458

History:	Gopala								03/22/2010		QC #3799
												Modified to loop multiple times if change produces a duplicate
												Added logic to update PersonsCampus table with UserName from camLogonInc
*******************************************************************/
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varErrorSPName		varchar(100)
DECLARE @varLogMsg				varchar(200)

Declare @DefaultUserFlag int  
Declare @UserPwdID int  

DECLARE @varStoredProc			varchar(200)
SET @varStoredProc = 'sp_Merge_br_Fix_Duplicate_UserName_Campus'

DECLARE @intRecordCount  	int  
DECLARE @intTotalRecords	int  

DECLARE @intRecordCount2  	int  
DECLARE @intTotalRecords2	int  

DECLARE @intCountAgain  	int  

/*
DECLARE @intJobsID 	as int,
		@bPrintOnly	as bit

SELECT	@intJobsID 	= xxxxx,
		@bPrintOnly	= 1

*/

BEGINJOB:

CREATE TABLE #tbl  
	(  
		RecordID		int  		Identity(1, 1) NOT NULL,  
		InitialUserName	varchar(50)
	)  


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

/*************************************************************************  
		Update PersonsCampus with UserName from camLogonInc QC#3799
		This helps identify duplicate logonids in Campus
*************************************************************************/   

	UPDATE	PC
	SET		[UserName] = cl.[UserName]
	FROM 	PersonsCampus PC 
			INNER JOIN camLogonInc cl 
				ON 	cl.LogonID 	= 	PC.LogonID 
	WHERE  	PC.[mapJobsID] = @intJobsID  
	AND 	PC.[UserName] IS NULL

/*************************************************************************  
		Fill temp table with data
*************************************************************************/   
INSERT INTO #tbl (InitialUserName)  

SELECT  [InitialUserName]
FROM  	Persons50 P
			INNER JOIN PersonsCampus PC ON PC.UserName = P.InitialUserName
WHERE  	P.[mapJobsID] = @intJobsID  
AND		(P.[ChangeFlag] IS NULL 	OR 		P.[ChangeFlag]	= 'I')

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


-- Get record count of all the Tables we are tracking changes on  
SELECT 	@intTotalRecords = COUNT(*)   
FROM 	#tbl
  
   
SET @intRecordCount = 0  

--	Loop Through all record
WHILE (@intRecordCount < @intTotalRecords)  
  	BEGIN  
   		SET @intRecordCount = @intRecordCount + 1  

		/*************************************************************************  
				Customize coding
		*************************************************************************/   
		CREATE TABLE #tbl2
		(  
				RecordID		int  		Identity(1, 1) NOT NULL,  
				SSN				char(11),
				InitialUserName	varchar(50)
		)  
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2
		
				GOTO ERRORHANDLER
		END
		
		/*************************************************************************  
				Fill temp2 table with data
		*************************************************************************/   
		INSERT INTO #tbl2 (SSN, InitialUserName)  

		SELECT  
				P.[SSN],
				P.[InitialUserName]
		FROM  	Persons50 AS P
				INNER JOIN #tbl AS t	ON	t.[InitialUserName]	=	P.[InitialUserName]
		WHERE  	[mapJobsID] = @intJobsID
		AND		t.[RecordID]  = @intRecordCount
		ORDER BY
				P.[SSN]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 4

				GOTO ERRORHANDLER
			END


		-- Get record count of all the Tables we are tracking changes on  
		SELECT 	@intTotalRecords2 = COUNT(*)   
		FROM 	#tbl2


		SET @intRecordCount2 = 0  

		--	Loop Through all record
		WHILE (@intRecordCount2 < @intTotalRecords2)  
			BEGIN  
		   		SET @intRecordCount2 = @intRecordCount2 + 1  

				IF @intRecordCount2 > 0
					BEGIN
						IF @bPrintOnly = 1
							BEGIN
								SELECT  
										t2.[SSN],
										t2.[InitialUserName],
										t2.[InitialUserName] + CAST(@intRecordCount2 AS varchar)
								FROM  	#tbl2 AS t2
								WHERE	t2.[RecordID]	=	@intRecordCount2
							END
						ELSE
							BEGIN
								UPDATE	P
								SET		[InitialUserName] = P.[InitialUserName] + CAST(@intRecordCount2 AS varchar)
								FROM	Persons50 AS P
										INNER JOIN #tbl2 AS t2	ON	t2.[RecordID]	=	@intRecordCount2
																AND	t2.[SSN]		=	P.[SSN]
								WHERE	P.[mapJobsID] = @intJobsID
							END

						IF @@ERROR != 0 
							BEGIN
								SET @intError = 5

								GOTO ERRORHANDLER
							END


					END
			END
			
		DROP TABLE #tbl2
		
   	END
   


DROP TABLE #tbl  

/********************************************************************
	Count again to see if the new updates caused any duplicates.
	If so, repeat the process.
	#3799
*********************************************************************/
SELECT  @intCountAgain  = Count(*)
FROM  	Persons50 P
			INNER JOIN PersonsCampus PC ON PC.UserName = P.InitialUserName
WHERE  	P.[mapJobsID] = @intJobsID  
AND		(P.[ChangeFlag] IS NULL 	OR 		P.[ChangeFlag]	= 'I')

IF @intCountAgain > 0
		GOTO BEGINJOB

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
			WHEN 1 THEN 'Error There was a Problem creating temp Tables'
			WHEN 2 THEN 'Error There was a Problem creating temp Tables2'
			WHEN 3 THEN 'Error There was a Problem Fill temp table with data'
			WHEN 4 THEN 'Error There was a Problem Fill temp2 table with data'
			WHEN 5 THEN 'Error There was a Problem updating InitialUserName'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
