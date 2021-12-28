CREATE PROCEDURE stage.sp_pb_pbBAFFDepOnlyInfoSelect
 @intEmployersID as Int ,
 @intJobsID as Int,
 @intFileLoadLogID as Int

AS  

/******************************************************************
Purpose :	This Proc will run insert into the DataOutpbBAFFDependents 
			table from the Plane.biz.
			

Inputs  :   EmployersID
			JobsID
			FileLoadLogID
		
Returns :   None

Authors	:	Gopala				10/30/2008

History:	
			
Notes:		
******************************************************************/

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 10004
	SET @intJobsID 				= 1188
	SET	@intFileLoadLogID		= -1
*/

DECLARE @varSPName 				varchar(200)
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
  
DECLARE @varStoredProc		varchar(200)
SET @varStoredProc = 'sp_pb_pbBAFFDepOnlyInfoSelect'

SET NOCOUNT ON

INSERT INTO DataOutpbBAFFDependents
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
--		[PersonsMapperID],
--		[DependentsMapperID],
--		[MapperID],
		[RecordType],
		[EmployeeSSN],
		[DependentsID],
		[DependentOrder],
		[IsBeneficiary],
		[FirstName],
		[MiddleName],
		[LastName],
		[Gender],
		[DependentSSN],
		[DateOfBirth],
		[MaritalStatusID],
		[SameAddressAsEmployee],
		[DependentRelationID],
		[DependentStatusID],
		[EmployerKey],
		[SalutationID]
--		[DependentGUID]
	)
  
SELECT   
	@intEmployersID,					--[mapEmployersID]
	@intJobsID,							--[mapJobsID]
	@intFileLoadLogID,					--[mapFileLoadLogID]
	P.PersonID,							--[PersonsID]
  	'DE',								--[RecordType]
  	P.SSN,	 							--[EmployeeSSN]
  	RTRIM(P.PersonID) + '' + RTRIM(DependentID),	--[DependentsID]
	PD.dependentId,						--[DependentOrder]
 	'1',								--[IsBeneficiary]
 	PD.FName,  							--[FirstName]
  	LEFT(PD.MName,15),					--[MiddleName]
  	PD.LName,  							--[LastName]
  	CASE
  		WHEN PD.Gender in ('M', '1') THEN '1' 
  		WHEN PD.Gender in ('F', '2') THEN '2'
  		ELSE '0'
  	END,								--[Gender]
  	PD.SSN,  							--[DependentSSN]
 	CONVERT(varchar, CAST(PD.DateOfBirth as datetime),101) AS DateOfBirth,  		--[DateOfBirth]
	CASE MS.MaritalStatusDesc			
		WHEN '' THEN '0'
		WHEN 'Unknown' THEN '0'
		WHEN 'N/A' THEN '0'
		WHEN 'Single' THEN '1'
		WHEN 'Married' THEN '2'
		WHEN 'Divorced' THEN '3'
		WHEN 'Separated' THEN '4'
		WHEN 'Widow' THEN '5'
		WHEN 'Legally Separated' THEN '6' 
	END,								--[MaritalStatusID]
	'1',								--[SameAddressAsEmployee],
	PD.RelationTypeId,					--[DependentRelationID],
	CASE PD.DependentStatusID
		WHEN -1	THEN '1'
		WHEN 1 	THEN '2'
		WHEN 2	THEN '3'
		WHEN 3	THEN '4'
		ELSE '1'
	END,								--[DependentStatusID]
	PD.ExternalKey,						--[EmployerKey]
	'0'									--[SalutationID],
--	PD.ExternalKey						--[DependentGUID]

FROM 	pbPersonDependent PD
        JOIN pbEmployer E				on 	E.employerID 		= 	PD.EmployerID
        JOIN pbPerson P   			on  P.PersonId 			= 	PD.PersonId
        JOIN pbUPCMaritalStatus MS	on  MS.MaritalStatusId 	= 	P.MaritalStatusID
WHERE 	PD.mapEmployersID 	= @intEmployersID 
AND		PD.mapJobsID		= @intJobsID
AND 	PD.relationtypeID !=0
AND		PD.DependentID > 0
AND		PD.RelationTypeId <> 6 --Others


/*
SELECT 
    	PB.Personid,
    	P.ssn,
    	E.employerID,
    	PB.beneficiaryId,
    	PB.LName,
    	MS.MaritalStatusDesc,
    	PB.relationTypeId
FROM 	personbeneficiary PB
    	JOIN Employer E				on 	E.employerID 		= 	PB.EmployerID
        JOIN Person P   			on  P.PersonId 			= 	PB.PersonId
        JOIN UPCMaritalStatus MS	on  MS.MaritalStatusId 	= 	P.MaritalStatusID
WHERE 	PB.employerID = @EmployerID 
AND		PB.mapJobsID			= @intJobsID
AND 	PB.relationtypeID !=0
*/  

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 6.6 Dependent Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
