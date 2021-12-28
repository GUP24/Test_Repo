SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate] (
											@intEmployersId int,
			     							@intJobsId int,
			     							@intFileLoadLogID int,
											@intPrintSQLOnly int = 0)
			     
/******************************************************************
Purpose :   This will move the Person Coverage Information from Campus to this database
			It will
			1.  Deletes the Table that is going to be loaded
			2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Christopher Richards	Created
			Hung Bui		Modified	07/17/2001
						1) Dropped LinkedServer
						2) Add LinkedServer
						3) Using variable names for ServerName, DatabaseName, UserName,
							and Password
			Christopher Richards	Modified	07/26/2001
						--Reads the Direction of the Load
						to grab the Source or Dest Server
						--Changed the Delete statement of the
						mapperCampus Tables so that just
						the records for the mapEmployersID 
						and mapJobs ID are Deleted

			Christopher Richards 	4.5 Compatible 		7/18/2002

			Hung Bui				5.0 Compatible 		04/02/2003
			
			Richard W Collins		Modified			08/23/2005
			Replaced TRUNC. with DELETE FROM and added Debug Print Parameter
*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 		int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

/*Delete the old records first */
DELETE FROM PersonCoverageCampus


/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.PersonCoverageCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[PersonsID],
				[CampusPersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[GoalAmount],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[Rate],
				[RatePer],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[PriorCoverageMonth],
				[ConfirmationFlag],
				[ConfirmationDateTime],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
		SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				PC.[PersonsCoverageID],
				Null,
				PC.[PersonsID],
				Null,
				PC.[ProductsID],
				PC.[OptionsID],
				PC.[EmployersID],
				PC.[eeCoverageLevelsID],
				PC.[CoverageBeginDate],
				PC.[CoverageChangeDate],
				PC.[CoverageEndDate],
				PC.[TerminationAssignmentDate],
				PC.[ProductStartDate],
				PC.[CarrierStartDate],
				PC.[CarrierTerminationDate],
				PC.[ProdOptCovTerminationDate],
				PC.[CoverageCostChangeDate],
				PC.[PseudoSSN],
				PC.[eeElectionTypeID],
				PC.[eeEventID],
				PC.[EventDate],
				PC.[PCPName1],
				PC.[PCPName2],
				PC.[EstPCP1Patient],
				PC.[EstPCP2Patient],
				PC.[AssignmentDate],
				PC.[PayPeriodCostPre],
				PC.[PayPeriodCostPost],
				PC.[GoalAmount],
				PC.[MonthlyCostPre],
				PC.[MonthlyCostPost],
				PC.[MonthlyPremium],
				PC.[Volume],
				PC.[EmployerKey],
				PC.[Rate],
				PC.[RatePer],
				PC.[TaxFlag],
				PC.[BillingCode],
				PC.[ReasonID],
				PC.[ReasonText],
				PC.[PriorCoverageMonth],
				0, 						--PC.[ConfirmationFlag],
				NULL,					--PC.[ConfirmationDateTime],
				PC.[DataChangeDate],
				PC.[AuditLogonID],
				Null
				'
		SELECT @varSql = @varSql + ' 
			FROM ' + @varLSPrefix + '[PersonCoverage] PC
				INNER JOIN ' + @varLSPrefix + '[Persons] P ON PC.PersonsID = P.PersonsID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
			WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
			AND		EL.LocationFlag = 0'
			
			
	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
         		GOTO ERRHANDLER
      		END


ERRHANDLER:

   IF @intErrNo = 0
	begin		
	     RAISERROR('New records could not be inserted into PersonCoverageCAMPUS table.', 16, 1)
   end 


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

