CREATE PROCEDURE stage.sp_Merge_GenerateUserNamePassword
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int,
								@intGenTypeFlag as int
								)

AS

/******************************************************************
Purpose :   This stored procedure creates user name and passwords
			for new employees and terminations depending on what is
			configured for each employer.

Inputs  :   @intEmployersID
			@intJobsID
		
Returns :   None

Authors	:	Gopala								04/21/2009		TD #3458

History:	Jeremy								07/27/2010
			Changed PersonInfoValueSync to PersonInfoValue50
*******************************************************************/
  
/*  
@intGenTypeFlag:  
UserNames:  
1 - <CompanyID><employee ssn> - DEFAULT  
2 - <CompanyID><Last Name><last 4 digits of ssn>  
3 - <employee email address>  
4 - <companyID><compnay provided value>  
Passwords:  
5 - <1st 4 Characters of last name><last 4 digits of ssn> - DEFAULT  
6 - <4 digit birth year><last 4 digits of ssn>  
7 - <First letter first name><First letter last name><6 digit birthdate mmddyy>  
8 - <first initial><last name><4 digit birth year>  
*/  

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE	@varTableName			varchar(100)
DECLARE @varLogMsg				varchar(200)
 
SET @varStoredProc = 'sp_Merge_GenerateUserNamePassword'

/******************************************************************
	Generate UserID and Passwords
******************************************************************/
SET @varLogMsg = 'Generate User name and Password'
  
IF (@intGenTypeFlag = 1)  
BEGIN  
	UPDATE	P
	SET		[InitialUserName] 	= 	E.UniqueKey + left(P.ssn,3) + substring(P.ssn,5,2) + right(P.ssn,4)
	FROM	Persons50 AS P
			INNER JOIN camEmployers E
				ON 	P.[EmployersID]	=	E.[EmployersID]
	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'
end  

else if (@intGenTypeFlag = 2)  
begin  
	UPDATE	P
	SET		[InitialUserName] 	= 	E.UniqueKey + P.lastname + right(P.ssn,4)
	FROM	Persons50 AS P
			INNER JOIN camEmployers E
				ON 	P.[EmployersID]	=	E.[EmployersID]
	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'
end  

else if (@intGenTypeFlag = 3)  
begin  
	UPDATE	P
	SET		[InitialUserName] 	= 	P.Email
	FROM	Persons50 AS P
			INNER JOIN camEmployers E
				ON 	P.[EmployersID]	=	E.[EmployersID]
	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'
end  

else if (@intGenTypeFlag = 4)  
begin  
	UPDATE	P
	SET		[InitialUserName] 	= E.UniqueKey + LEFT(PIV.InfoField8,40)
	FROM	Persons50 AS P
			INNER JOIN camEmployers E
				ON 	P.[EmployersID]	=	E.[EmployersID]
			INNER JOIN PersonInfoValue50 PIV
				ON 	P.[EmployersID]	=	PIV.[EmployersID]		--sprint h01 07/27/2010
				AND P.[PersonsID]	=	PIV.[PersonsID]        
	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'
end  

else if (@intGenTypeFlag = 5)  
begin  
	UPDATE	P
	SET		[InitialPassword] 	= 	left(P.lastname,4) + right(P.ssn, 4)
	FROM	Persons50 AS P
			INNER JOIN camEmployers E
				ON 	P.[EmployersID]	=	E.[EmployersID]
	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'
end  

else if (@intGenTypeFlag = 6)  
begin  
	UPDATE	P
	SET		[InitialPassword] 	= 	cast(datepart(yyyy, P.DateOfBirth) as varchar(4)) + right(P.SSN,4)
	FROM	Persons50 AS P
			INNER JOIN camEmployers E
				ON 	P.[EmployersID]	=	E.[EmployersID]
	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'
end  

else if (@intGenTypeFlag = 7)  
begin  
 	UPDATE	P
 	SET		[InitialPassword] 	= 	left(p.firstname,1) + left(p.lastname,1) + 
							CASE WHEN (DATEPART(M, P.DateOfBirth) < 10)
 									THEN '0' + CAST(DATEPART(M, P.DateOfBirth) as Varchar(1))
 									ELSE CAST(DATEPART(M, P.DateOfBirth) as Varchar(2))
 							END + 
  							CASE WHEN (DATEPART(D, P.DateOfBirth) < 10)
 									THEN '0' + CAST(DATEPART(D, P.DateOfBirth) as Varchar(1))
 									ELSE CAST(DATEPART(D, P.DateOfBirth) as Varchar(2))
 							END + 
							(CAST(DATEPART(YY, P.DateOfBirth) as Varchar(4)))
 	FROM	Persons50 AS P
 			INNER JOIN camEmployers E
 				ON 	P.[EmployersID]	=	E.[EmployersID]
 	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'
end 

else if (@intGenTypeFlag = 8)  
begin  
 	UPDATE	P
 	SET		[InitialPassword] 	= 	left(P.firstname,1) + P.lastname + cast(datepart(yy,P.DateOfBirth) as varchar(4))
 	FROM	Persons50 AS P
 			INNER JOIN camEmployers E
 				ON 	P.[EmployersID]	=	E.[EmployersID]
 	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'
end  

else  
begin  
 	UPDATE	P
 	SET		[InitialUserName] 	= 	E.UniqueKey + P.SSN,
 			[InitialPassword]	=	E.UniqueKey + P.SSN
 	FROM	Persons50 AS P
 			INNER JOIN camEmployers E
 				ON 	P.[EmployersID]	=	E.[EmployersID]
 	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'
end  
  
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate - ReHire', 1, -1, @@ERROR

/**********************************************************************
	SET USERNAME FROM INITIALUSERNAME
***********************************************************************/

	UPDATE	P
	SET		[UserName] 	= 	P.[InitialUserName]
	FROM	Persons50 AS P
			INNER JOIN camEmployers E
				ON 	P.[EmployersID]	=	E.[EmployersID]
	WHERE	P.[mapJobsID] 			=	@intJobsID
	AND 	P.ChangeFlag = 'I'

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem generating Username and passwords'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
