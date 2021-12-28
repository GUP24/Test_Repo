
CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_GBOPHB_BAFF_Conversion]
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

Authors	:	Bobby Viall			02/21/2012

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_bSwift_GBOPHB_BAFF_Conversion'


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
           --,[HourlyRate2]
           --,[BenefitsBaseSalary]
           ,[HoursPerWeek]
           ,[MiddleInitial]
           --,[Suffix]
           ,[SocialSecurityNumber]
           ,[DateofBirth]
           ,[Gender]
           ,[MaritalStatus]
           ,[HireDate]
           --,[RehireDate]
           ,[SeniorityDate]
           ,[TimeStatus]
           ,[PayFrequency]
           ,[AddressEffectiveDate]
           ,[HomeAddress1]
           ,[HomeAddress2]
           ,[City]
           ,[State]
           ,[Zip]
           ,[HomePhone]
           --,[CellPhone]
           ,[WorkPhone]
           ,[Homeemail]
           
           ,[LoginAccess]
		   ,[UserName]
		   ,[LOAStartDate]
		   ,[LOAEndDate]
		   ,[LOAStatus]
		   ,[LOAPayStatus]
           
           ,[EmploymentStatus]
           ,[EmploymentStatusEffectiveDate]
           ,[TerminationReason]
           ,[TerminationDate]
           ,[TermCode]
           ,[LocationCode]
           ,[LocationEffectiveDate]
           
           ,[DemographicField1]
           ,[EmploymentField2]
           ,[EmploymentField3]
           ,[EmploymentDropDown2]
           ,[EmploymentDropDown3]
           ,[EmploymentDropDown4]
           ,[TesterYN]
           ,[AutoEnroll])
           --,[ImportOption])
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
			'19559',																-- [GroupNumber]
			REPLACE(REPLACE(EM.SSN,'-',''),',',' '),								-- [UserID]
			EM.EmployerKey,															-- [EmployeeID]
			'E',																	-- [Relation]
			REPLACE(EM.FirstName,',',' '),											-- [FirstName]
			REPLACE(EM.LastName,',',' '),											-- [LastName]
			EM.ClassID,																-- [BenefitClassCode]
			EM.ClassDate,															-- [BenefitClassDate]
		CONVERT(varchar, GetDate(),101),										-- [CompensationDate]
			EM.Salary1Value,														-- [Salary]
		--EM.Salary3Value,														-- [HourlyRate2]
		--EM.Salary1Value,														-- [BenefitsBaseSalary]
			EM.HoursWorkedPerWeek,													-- [HoursPerWeek]
			LEFT(EM.MiddleName,1),													-- [MiddleInitial]
		--EM.NameSuffix,															-- [Suffix]
			REPLACE(EM.SSN,',',' '),												-- [SocialSecurityNumber]
			EM.DateOfBirth,															-- [DateOfBirth]
			CASE EM.GenderID
				WHEN '2' THEN 'F'
				ELSE 'M'
				END,																-- [Gender]
			CASE EM.MaritalStatusID
				WHEN '2' THEN '3'
				WHEN '3' THEN '1'
				WHEN '5' THEN '5'
				ELSE '4'
				END,																-- [MaritalStatus]
			EM.HireDate,															-- [HireDate]
		--EM.HireDate,															-- [RehireDate]
			EM.AdjustedHireDate,													-- [SeniorityDate]
			'1',																	-- [TimeStatus]
			'1',																	-- [PayFrequency]
			EM.AddressChangeDate,													-- [AddressEffectiveDate]
			REPLACE(EM.[Address],',',' '),											-- [HomeAddress1]
			REPLACE(EM.[Address2],',',' '),											-- [HomeAddress2]
			REPLACE(EM.City,',',' '),												-- [City]
			REPLACE(EM.[State],',',' '),											-- [State]
			REPLACE(EM.Zip,',',' '),												-- [Zip]
			REPLACE(EM.HomePhone,',',' '),											-- [HomePhone]
		--REPLACE(EM.CellularPhone,',',' '),										-- [CellPhone]
			REPLACE(EM.WorkPhone,',',' '),											-- [WorkPhone]
			REPLACE(EM.Email,',',' '),												-- [Homeemail]
			
			'1',																	-- [LoginAccess]
			EM.[InitialUserName],													-- [UserName]
			EM.[LeaveOfAbsenceDate],												-- [LOAStartDate]
			EM.[LeaveOfAbsenceReturnDate],											-- [LOAEndDate]
			CASE
				WHEN EM.PersonStatusID = '4'			THEN '7'
				WHEN EM.PersonStatusID = '20'			THEN '1'
				WHEN EM.PersonStatusID = '17'			THEN '5'
				ELSE '0'
				END,																-- [LOAStatus]
			'2',																	-- [LOAPayStatus]
			
			CASE
				WHEN EM.PersonStatusID = '1'			THEN 'T'
				WHEN EM.PersonStatusID = '2'			THEN NULL
				WHEN EM.PersonStatusID = '3'			THEN 'R'
				ELSE 'A'
				END,																-- [EmploymentStatus]
			CASE
				WHEN EM.PersonStatusID = '1'			THEN EM.TerminationDate
				WHEN EM.PersonStatusID = '2'			THEN NULL
				WHEN EM.PersonStatusID = '3'			THEN EM.RetirementDate
				WHEN EM.PersonStatusID IN ('4','20')	THEN EM.LeaveofAbsenceDate
				WHEN EM.PersonStatusID = '17'			THEN EM.LTDDate
				ELSE EM.HireDate
				END,																-- [EmploymentStatusEffectiveDate]
			CASE				
				WHEN EM.PersonStatusID = '1'			THEN '1'
				WHEN EM.PersonStatusID = '3'			THEN '2'
				WHEN EM.PersonStatusID IN ('4','20')	THEN '3'
				WHEN EM.PersonStatusID = '17'			THEN '20'
				ELSE NULL
				END,																-- [TerminationReason]
			CASE
				WHEN EM.PersonStatusID = '1'			THEN EM.TerminationDate
				WHEN EM.PersonStatusID = '3'			THEN EM.RetirementDate
				ELSE NULL
				END,																-- [TerminationDate]
	--CASE
	--	WHEN EM.OrgField1ID = 'V'	THEN '1'
	--	WHEN EM.OrgField1ID = 'C'	THEN '2'
	--	WHEN EM.OrgField1ID = '0'	THEN '2'
	--	ELSE ''
	--	END,																-- [TermCode]
			EM.EmployersLocationName,												-- [LocationCode]
			EM.LocationChangeDate,													-- [LocationEffectiveDate]
			EM.Title,																-- [EmploymentField1] 
			EM.Department,															-- [EmploymentField2]
			EM.InfoField1,															-- [EmploymentField3]
			EM.InfoField2,															-- [EmploymentField4]
			EM.PayCheckFreq,														-- [EmploymentField5]
			EM.InfoField3,															-- [BenefitField1]
			EM.ClassDate,															-- [BenefitField1EffectiveDate]
			'0',																	-- [TesterYN]
			'1'																	-- [AutoEnroll]
	FROM	BAFFInEmployees EM
	WHERE	EM.mapJobsID	= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
           ,[MiddleInitial]
           ,[SocialSecurityNumber]
           ,[DateofBirth]
           ,[Gender]
           ,[MemberStatus]
           ,[TesterYN])
	SELECT	@intJobID,																-- [mapJobID]
			@intLogLoadID,															-- [mapJobRunLogID]
			1,																		-- [mapDirectionFlag]
			0,																		-- [mapSystemID]
			@intClientID,															-- [mapClientID]
			'DE',																	-- [mapRecordType]
			NULL,																	-- [mapActionCode]
			NULL,																	-- [mapErrorCode]
			
			@intClientID,															-- [ClientGroupID]
			NULL,																	-- [ClientKey]
			REPLACE(REPLACE(EM.SSN,'-',''),',',' '),								-- [SubscriberID]
			REPLACE(REPLACE(DE.SSN,'-',''),',',' '),								-- [MemberID]
           
			NULL,																	-- [ImportTypeCode]
			'19559',																-- [GroupNumber]
			REPLACE(REPLACE(EM.SSN,'-',''),',',' '),								-- [UserID]
			EM.EmployerKey,															-- [EmployeeID]
			'S',																	-- [Relation]
			REPLACE(DE.FirstName,',',' '),											-- [FirstName]
			REPLACE(DE.LastName,',',' '),											-- [LastName]
			LEFT(DE.MiddleName,1),													-- [MiddleInitial]
			REPLACE(DE.SSN,',',' '),												-- [SocialSecurityNumber]
			IsNull(DE.DateOfBirth, '01/01/1900'),									-- [DateOfBirth]
			CASE DE.Gender
				WHEN '2' THEN 'F'
				ELSE 'M'
				END,																-- [Gender]
			'0',																	-- [MemberStatus]
			'0'																		-- [TesterYN]
	FROM	BAFFInEmployees EM
	INNER JOIN BAFFInDependents DE
		ON	EM.mapJobsID	= DE.mapJobsID
		AND	EM.PersonsID	= DE.PersonsID
	WHERE	EM.mapJobsID	= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



	UPDATE	DataIOImport              
	SET		UserID   = UserID + '00' + ActivityRank
	FROM	DataIOImport Cov              
	INNER JOIN (SELECT	MC.mapRecordId, Rank() OVER (PARTITION BY MC.PlanId, MC.MemberID              
					ORDER BY MC.CoverageChangeDate DESC, MC.EnrollId DESC
					) AS ActivityRank              
				FROM	DataIOImport MC               
				WHERE	MC.mapJobID		= @intJobId
					AND MC.mapErrorCode	IS NULL           
					) AS Latest              
		ON	Latest.mapRecordId = Cov.mapRecordId              
	WHERE	Latest.ActivityRank > 1 



	UPDATE	DataIOMemberCoverage              
	SET		mapErrorCode   = 70              
	FROM	DataIOMemberCoverage Cov              
	INNER JOIN (SELECT [MC].[mapRecordId], Rank() OVER (PARTITION BY [MC].[PlanId],[MC].[MemberID]              
				ORDER BY MC.CoverageChangeDate DESC, MC.EnrollId DESC) AS ActivityRank              
				FROM DataIOMemberCoverage MC               
				WHERE MC.mapJobID    = @intJobId             
					--AND MC.mapClientID   = @intClientId             
					AND MC.mapDirectionFlag  = @intDirectionFlag             
					AND MC.mapErrorCode   IS NULL             
					AND MC.PendingCoverageFlag = 0             
					) AS Latest              
		ON	Latest.mapRecordId = Cov.mapRecordId              
	WHERE	Latest.ActivityRank > 1 


	


RETURN



ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO