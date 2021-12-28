CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_Plano_BAFF_Conversion]
	(  
		@intClientID  		as int,   
		@intJobID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This proc will map BAFF EM data to the bSwift import spec 

Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			05/26/2011

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_bSwift_Plano_BAFF_Conversion'


SELECT	@intTestMode		= TestMode,
		@intAuditMode  		= AuditMode,  
		@intTrackChanges	= OutboundChangesOnly
FROM	mapJobsPrefs
WHERE	mapJobsID			= @intJobID


INSERT INTO DataIOImport
           ([mapJobID]
           ,[mapJobRunLogID]
           ,[mapDirectionFlag]
           ,[mapSystemID]
           ,[mapClientID]
           ,[mapRecordType]
           ,[mapActionCode]
           ,[mapErrorCode]
           ,[ClientGroupID]
           ,[ClientKey]
           ,[SubscriberID]
           ,[MemberID]
           
           ,[ImportTypeCode]
           ,[GroupNumber]
           ,[UserID]
           ,[EmployeeID]
           ,[Relation]
           ,[FirstName]
           ,[LastName]
           ,[BenefitClassCode]
           ,[BenefitClassDate]
           ,[CompensationDate]
           ,[Salary]
           ,[HoursPerWeek]
           ,[MiddleInitial]
           ,[Suffix]
           ,[SocialSecurityNumber]
           ,[DateofBirth]
           ,[Gender]
           ,[MaritalStatus]
           ,[HireDate]
           ,[RehireDate]
           ,[TimeStatus]
           ,[PayFrequency]
           ,[AddressEffectiveDate]
           ,[HomeAddress1]
           ,[HomeAddress2]
           ,[City]
           ,[State]
           ,[Zip]
           ,[HomePhone]
           ,[UserName]
           ,[DepartmentCode]
           ,[EmploymentStatus]
           ,[EmploymentStatusEffectiveDate]
           ,[TerminationReason]
           ,[TerminationDate]
           ,[LocationCode]
           ,[LocationEffectiveDate]
           ,[TesterYN]
           ,[AutoEnroll]
           ,[ImportOption])
	SELECT	@intJobID,																-- [mapJobID]
			@intLogLoadID,															-- [mapJobRunLogID]
			1,																		-- [mapDirectionFlag]
			0,																		-- [mapSystemID]
			@intClientID,															-- [mapClientID]
			'EM',																	-- [mapRecordType]
			NULL,																	-- [mapActionCode]
			NULL,																	-- [mapErrorCode]
			
			@intClientID,															-- [ClientGroupID]
			NULL,																	-- [ClientKey]
			REPLACE(REPLACE(EM.SSN,'-',''),',',' '),								-- [SubscriberID]
			REPLACE(REPLACE(EM.SSN,'-',''),',',' '),								-- [MemberID]
           
			NULL,																	-- [ImportTypeCode]
			'18711',																-- [GroupNumber]
			REPLACE(REPLACE(EM.SSN,'-',''),',',' '),								-- [UserID]
			REPLACE(LTRIM(REPLACE(EM.FirstName,',',' ')) + 
					LTRIM(LEFT(EM.LastName,1)) + 
					RTRIM(RIGHT(EM.SSN,4)),' ',''),									-- [EmployeeID]
			CASE
				WHEN EM.RecordType = 'EM'	THEN 'E'
				END,																-- [Relation]
			REPLACE(EM.FirstName,',',' '),											-- [FirstName]
			REPLACE(EM.LastName,',',' '),											-- [LastName]
			CASE
				WHEN EM.ClassID = 1 THEN '01'
				ELSE '02'
				END,																-- [BenefitClassCode]
			EM.ClassDate,															-- [BenefitClassDate]
			EM.HireDate,															-- [CompensationDate]
			EM.Salary1Value,														-- [Salary]
			EM.HoursWorkedPerWeek,													-- [HoursPerWeek]
			LEFT(EM.MiddleName,1),													-- [MiddleInitial]
			EM.NameSuffix,															-- [Suffix]
			REPLACE(REPLACE(EM.SSN,'-',''),',',' '),								-- [SocialSecurityNumber]
			EM.DateOfBirth,															-- [DateOfBirth]
			CASE EM.GenderID
				WHEN '1' THEN 'M'
				WHEN '2' THEN 'F'
				ELSE EM.GenderID
				END,																-- [Gender]
			CASE EM.MaritalStatusID
				WHEN '1' THEN '4'
				WHEN '2' THEN '3'
				ELSE NULL
				END,																-- [MaritalStatus]
			EM.AdjustedHireDate,													-- [HireDate]
			EM.HireDate,															-- [RehireDate]
			'1',																	-- [TimeStatus]
			'1',																	-- [PayFrequency]
			EM.AddressChangeDate,													-- [AddressEffectiveDate]
			REPLACE(EM.[Address],',',' '),											-- [HomeAddress1]
			REPLACE(EM.[Address2],',',' '),											-- [HomeAddress2]
			REPLACE(EM.City,',',' '),												-- [City]
			REPLACE(EM.[State],',',' '),											-- [State]
			REPLACE(EM.Zip,',',' '),												-- [Zip]
			REPLACE(EM.HomePhone,',',' '),											-- [HomePhone]
			REPLACE(LTRIM(REPLACE(EM.FirstName,',',' ')) + 
					LTRIM(LEFT(EM.LastName,1)) + 
					RTRIM(RIGHT(EM.SSN,4)),' ',''),									-- [UserName]
			NULL,																	-- [DepartmentCode]
			CASE
				WHEN EM.PersonStatusID = '14'			THEN 'A'
				WHEN EM.PersonStatusID = '1'			THEN 'T'
				END,																-- [EmploymentStatus]
			EM.HireDate,															-- [EmploymentStatusEffectiveDate]
			CASE
				WHEN EM.PersonStatusID = '1'			THEN '1'
				ELSE NULL
				END,																-- [TerminationReason]
			EM.TerminationDate,														-- [TerminationDate]
			'1',																	-- [LocationCode]
			NULL,																	-- [LocationEffectiveDate]
			@intTestMode,															-- [TesterYN]
			'1',																	-- [AutoEnroll]
			'1'																		-- [ImportOption]
	FROM	BAFFInEmployees EM
	WHERE	EM.mapJobsID	= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


	


RETURN



ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN