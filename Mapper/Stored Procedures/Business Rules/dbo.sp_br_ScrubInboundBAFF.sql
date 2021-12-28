--EXEC DBA.StageToDBO

/*   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_ScrubInboundBAFF]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_ScrubInboundBAFF]
GO
*/


CREATE PROCEDURE [STAGE].[sp_br_ScrubInboundBAFF]
								(
								@intJobsID 				as int 
								)						
								
AS


/******************************************************************
Purpose :	This Proc will scrub the inbound BAFF tables for loading client
			data to a sub-production region
			

Inputs  :  	@intJobsID					=	Mapper Job ID
					
Returns :   None

Authors	:	Richard W Collins		05/12/2008

History:	Richard W Collins		05/12/2008		Created		

			Gopala					01/20/2009		Modified TD #3359
									Added Scrubbing logic for BAFFInEmployeeCoverage
									
			Richard W Collins		03/19/2009		Modified TD #3421
									Added CVS-Caremark tables to scrubber

Notes:		

Sample:

	
exec 		sp_br_ScrubInboundBAFF 		
*******************************************************************/

DECLARE @varEmployersID as varchar(50)
DECLARE @intEmployersID as int

DECLARE @bitScrub as bit
DECLARE @varInboundScrubOverride as varchar(255)

SET NOCOUNT ON

/*************************************************************************
	Retrieve Campus EmployersID
*************************************************************************/

SELECT 	@varEmployersID = CAST(me.[SourceExternalID] as varchar),
		@intEmployersID = me.[mapEmployersID]
FROM	mapEmployers me
		INNER JOIN mapJobs mj
			ON mj.mapEmployersID = me.mapEmployersID
WHERE	mj.mapJobsID = @intJobsID

/*************************************************************************
	Read Job registry key checking to see if we are turning off scrubber
	for inbound job (used for test files without live client data)
*************************************************************************/

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'InboundScrubOverride', @varInboundScrubOverride OUTPUT


/*************************************************************************
	Check to ensure inbound scrub is active
*************************************************************************/

IF(EXISTS(SELECT * FROM mapServerAddresses WHERE mapServerAddressesID = 1 AND Scrub = 1) AND ISNULL(@varInboundScrubOverride,'0') = '0')
BEGIN

	/*************************************************************************
		BAFFInEmployees
	*************************************************************************/

	UPDATE	EM
	SET		Email = 'bogus@unum.com', 
			SSN = left(ssn,4) + case (len(cast(substring(ssn,9,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar),2) end + '-' + substring(ssn,6,1) + right(ssn,1) + substring(ssn,5,1) + substring(ssn,8,1),
			Address = '1 Fountain Square',
			Address2 = null,
			Homephone = null 
	FROM 	BAFFInEmployees EM

	/*************************************************************************
		ArchiveBAFFInEmployees
	*************************************************************************/
	UPDATE	EM
	SET		Email = 'bogus@unum.com', 
			SSN = left(ssn,4) + case (len(cast(substring(ssn,9,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar),2) end + '-' + substring(ssn,6,1) + right(ssn,1) + substring(ssn,5,1) + substring(ssn,8,1),
			Address = '1 Fountain Square',
			Address2 = null,
			Homephone = null 
	FROM 	ArchiveBAFFInEmployees EM

	/*************************************************************************
		BAFFInDependents
	*************************************************************************/

	UPDATE	DE
	SET		Email = 'bogus@unum.com', 
			EmployeeSSN = left(EmployeeSSN,4) + case (len(cast(substring(EmployeeSSN,9,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(EmployeeSSN,9,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(EmployeeSSN,9,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(EmployeeSSN,9,2) as int) + @varEmployersID as varchar),2) end + '-' + substring(EmployeeSSN,6,1) + right(EmployeeSSN,1) + substring(EmployeeSSN,5,1) + substring(EmployeeSSN,8,1),
			SSN = left(ssn,4) + case (len(cast(substring(ssn,9,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar),2) end + '-' + substring(ssn,6,1) + right(ssn,1) + substring(ssn,5,1) + substring(ssn,8,1),
			Address = '1 Fountain Square',
			Address2 = null,
			Homephone = null 
	FROM 	BAFFInDependents DE

	/*************************************************************************
		ArchiveBAFFInDependents
	*************************************************************************/

	UPDATE	DE
	SET		Email = 'bogus@unum.com', 
			EmployeeSSN = left(EmployeeSSN,4) + case (len(cast(substring(EmployeeSSN,9,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(EmployeeSSN,9,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(EmployeeSSN,9,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(EmployeeSSN,9,2) as int) + @varEmployersID as varchar),2) end + '-' + substring(EmployeeSSN,6,1) + right(EmployeeSSN,1) + substring(EmployeeSSN,5,1) + substring(EmployeeSSN,8,1),
			SSN = left(ssn,4) + case (len(cast(substring(ssn,9,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar),2) end + '-' + substring(ssn,6,1) + right(ssn,1) + substring(ssn,5,1) + substring(ssn,8,1),
			Address = '1 Fountain Square',
			Address2 = null,
			Homephone = null 
	FROM 	ArchiveBAFFInDependents DE

	/*************************************************************************
		BAFFInEmployeeCoverage
	*************************************************************************/

	UPDATE	EC
	SET		
			SSN = left(ssn,4) + case (len(cast(substring(ssn,9,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(ssn,9,2) as int) + @varEmployersID as varchar),2) end + '-' + substring(ssn,6,1) + right(ssn,1) + substring(ssn,5,1) + substring(ssn,8,1)
	FROM 	BAFFInEmployeeCoverage EC
	
	
	/*************************************************************************
		DataInCVSCaremarkLife
	*************************************************************************/

	UPDATE	DI
	SET		SSN = left(ssn,3) + case (len(cast(substring(ssn,7,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(ssn,7,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(ssn,7,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(ssn,7,2) as int) + @varEmployersID as varchar),2) end + substring(ssn,5,1) + right(ssn,1) + substring(ssn,4,1) + substring(ssn,6,1),
			Address1 = 'One Fountain Sq',
			Address2 = null
	FROM 	DataInCVSCaremarkLife DI
	
		
	-- Spouse record
	UPDATE	DI
	SET		Sp_SSN = left(Sp_SSN,3)+ case (len(cast(substring(Sp_SSN,7,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(Sp_SSN,7,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(Sp_SSN,7,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(Sp_SSN,7,2) as int) + @varEmployersID as varchar),2) end + substring(Sp_SSN,5,1) + right(Sp_SSN,1) + substring(Sp_SSN,4,1) + substring(Sp_SSN,6,1)
	FROM 	DataInCVSCaremarkLife DI
	WHERE	ISNULL(DI.Sp_SSN,'000-00-0000') != '000-00-0000'
	
		
	/*************************************************************************
		DataInCVSCaremarkSTDLTD
	*************************************************************************/
	
	UPDATE	DI
	SET		Empl_SSN = left(Empl_SSN,3)+ case (len(cast(substring(Empl_SSN,7,2) as int) + @varEmployersID)) when 1 then cast(0 as varchar) + cast(cast(substring(Empl_SSN,7,2) as int) + @varEmployersID as varchar) when 2 then cast(cast(substring(Empl_SSN,7,2) as int) + @varEmployersID as varchar) else right(cast(cast(substring(Empl_SSN,7,2) as int) + @varEmployersID as varchar),2) end + substring(Empl_SSN,5,1) + right(Empl_SSN,1) + substring(Empl_SSN,4,1) + substring(Empl_SSN,6,1),
			Address1 = 'One Fountain Sq',
			Address2 = null,
			Phone = null 
	FROM 	DataInCVSCaremarkSTDLTD DI

	
END

SET NOCOUNT OFF

GO


--EXEC DBA.StageToDBO