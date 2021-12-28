create procedure stage.sp_DataIO_Move_DW_Coverage_to_DataIO_Member
       (
        @intClientID  int,
        @intJobID    int,
        @intSystemID  int,
        @intJobRunLogID  int,
        @intDirectionFlag int
       )

AS

/******************************************************************
Purpose :	This Proc will populate the member DataIO table(s).

Table(s):	DataIOMemberCoverage

Inputs	:	mapClientID
			mapJobID
			mapSystemID
			mapJobRunLogID
			mapDirectionFlag

Returns :   None

Authors :	Jeremy Gannaway		12/22/2011

History	:   Jeremy Gannaway		01/06/2012
			 -Added distinct clause to select

Notes	:

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)
DECLARE @varDWGroupID		varchar(20)
DECLARE @varClientGroupID	varchar(20)
DECLARE	@vcRegValue			varchar(255)
DECLARE @changesOnly		bit

SET  @varSPName = 'sp_DataIO_Move_DW_Coverage_to_DataIO_Member'

/*************************************************************************
 Move Data from dwCoverage to DataIOMember
*************************************************************************/

SET  @varLogMsg = 'Move Data from dwCoverage to DataIOMember'

INSERT INTO	DataIOMember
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
		,[MemberGUID]
		,[TestFlag]
		,[RelationCode]
		,[SSN]
		,[DependentOrder]
		,[BeneficiaryCode]
		,[VerificationFlag]
		,[VerificationEffectiveDate]
		,[EmploymentStatusCode]
		,[EmploymentStatusEffectiveDate]
		,[MemberStatusCode]
		,[MemberStatusEffectiveDate]
		,[ClassCode]
		,[ClassEffectiveDate]
		,[LocationCode]
		,[LocationEffectiveDate]
		,[DepartmentCode]
		,[DepartmentEffectiveDate]
		,[JobTitleCode]
		,[JobTitleEffectiveDate]
		,[OccupationCode]
		,[HoursWorkedPerWeek]
		,[PayCycleCode]
		,[PayStatusCode]
		,[PayCheckFreq]
		,[BirthDate]
		,[BirthState]
		,[HireDate]
		,[RehireDate]
		,[AdjustedHireDate]
		,[TerminationDate]
		,[RetirementDate]
		,[LOABeginDate]
		,[LOAEndDate]
		,[LOAStatusCode]
		,[LOAPayStatusCode]
		,[LTDBeginDate]
		,[LTDEndDate]
		,[DeathDate]
		,[DisabledFlag]
		,[LoginUserName]
		,[LoginPassword]
		,[GenderCode]
		,[MaritalStatusCode]
		,[NamePrefix]
		,[NameFirst]
		,[NameMiddle]
		,[NameLast]
		,[NameSuffix]
		,[Address1]
		,[Address2]
		,[City]
		,[State]
		,[Zip]
		,[County]
		,[Country]
		,[AddressEffectiveDate]
		,[OverrideEligibilityFlag]
		,[OverrideZip]
		,[OverrideState]
		,[HomePhone]
		,[CellPhone]
		,[WorkPhone]
		,[WorkPhoneExt]
		,[Fax]
		,[Email])
SELECT DISTINCT	
		 @intJobID								-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,'ME'									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,E.ClientGroupID						-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,DW.SSN									-- [SubscriberID]
		,DW.SSN									-- [MemberID]
		
		,NULL									-- [MemberGUID]
		,0										-- [TestFlag]
		,'1'									-- [RelationCode]
		,DW.SSN									-- [SSN]
		,NULL									-- [DependentOrder]
		,NULL									-- [BeneficiaryCode]
		,NULL									-- [VerificationFlag]
		,NULL									-- [VerificationEffectiveDate]
		,NULL									-- [EmploymentStatusCode]
		,NULL									-- [EmploymentStatusEffectiveDate]
		,NULL									-- [MemberStatusCode]
		,NULL									-- [MemberStatusEffectiveDate]
		,NULL									-- [ClassCode]
		,NULL									-- [ClassEffectiveDate]
		,NULL									-- [LocationCode]
		,NULL									-- [LocationEffectiveDate]
		,NULL									-- [DepartmentCode]
		,NULL									-- [DepartmentEffectiveDate]
		,NULL									-- [JobTitleCode]
		,NULL									-- [JobTitleEffectiveDate]
		,NULL									-- [OccupationCode]
		,NULL									-- [HoursWorkedPerWeek]
		,NULL									-- [PayCycleCode]
		,NULL									-- [PayStatusCode]
		,NULL									-- [PayCheckFreq]
		,NULL									-- [BirthDate]
		,NULL									-- [BirthState]
		,NULL									-- [HireDate]
		,NULL									-- [RehireDate]
		,NULL									-- [AdjustedHireDate]
		,NULL									-- [TerminationDate]
		,NULL									-- [RetirementDate]
		,NULL									-- [LOABeginDate]
		,NULL									-- [LOAEndDate]
		,NULL									-- [LOAStatusCode]
		,NULL									-- [LOAPayStatusCode]
		,NULL									-- [LTDBeginDate]
		,NULL									-- [LTDEndDate]
		,NULL									-- [DeathDate]
		,NULL									-- [DisabledFlag]
		,NULL									-- [LoginUserName]
		,NULL									-- [LoginPassword]
		,NULL									-- [GenderCode]
		,NULL									-- [MaritalStatusCode]
		,NULL									-- [NamePrefix]
		,CASE									-- [NameFirst]
			WHEN RTRIM(OwnerName) = '' THEN ''
			ELSE LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))
		 END
		,NULL									-- [NameMiddle]
		,CASE									-- [NameLast]
			WHEN RTRIM(OwnerName) = '' THEN ''
			ELSE RTRIM(REPLACE(OwnerName, RTRIM(', ' + LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))), ''))
		 END
		,NULL									-- [NameSuffix]
		,NULL									-- [Address1]
		,NULL									-- [Address2]
		,NULL									-- [City]
		,NULL									-- [State]
		,NULL									-- [Zip]
		,NULL									-- [County]
		,NULL									-- [Country]
		,NULL									-- [AddressEffectiveDate]
		,NULL									-- [OverrideEligibilityFlag]
		,NULL									-- [OverrideZip]
		,NULL									-- [OverrideState]
		,NULL									-- [HomePhone]
		,NULL									-- [CellPhone]
		,NULL									-- [WorkPhone]
		,NULL									-- [WorkPhoneExt]
		,NULL									-- [Fax]
		,NULL									-- [Email]
FROM dwCoverage DW
	INNER JOIN mapDWEmployers E
		ON DW.GroupID = E.dwSrcGroupID
	INNER JOIN mapJobs J
		ON J.mapEmployersID = E.mapClientID
WHERE J.mapJobsID = @intJobID

IF @@ERROR != 0
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

RETURN

ERRORHANDLER:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var
 SELECT @varMessage =
  CASE @intError
   WHEN 1 THEN 'Error - There was a problem inserting DataIOMemberCoverage records. '
  END

 --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
 RAISERROR(@varMessage, 16, 1)

 RETURN


go
dba.stagetodbo
go
