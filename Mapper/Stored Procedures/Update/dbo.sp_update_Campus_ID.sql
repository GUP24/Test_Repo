/****** Object:  Stored Procedure dbo.sp_update_Campus_ID    Script Date: 3/10/2006 3:37:05 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[sp_update_Campus_ID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_Campus_ID]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_Campus_ID    Script Date: 3/10/2006 3:37:05 PM ******/

CREATE PROCEDURE [dbo].[sp_update_Campus_ID]
	@iJobID		int,
	@vcTN		varchar(255),
	@iMapperID	int,
	@iCampusID	int,
	@iAPCID		int

/******************************************************************
Purpose :   This stored procedure will update the Campus ID in Mapper 
			table to the value newly assigned and inserted into Campus

Inputs  :	@vcTN		mapper table name
			@iMapperID	original Mapper ID
			@iCampusID	the new campus ID that was just inserted into Campus
			@iAPCID		app person coverage id

Returns :   NONE

Authors :	Thuy Bui	02/24/2006	
*******************************************************************/

AS

DECLARE @vcMsg	varchar(255)

SET NOCOUNT ON

DECLARE @intErrNo		int

BEGIN TRANSACTION Update_CampusPersonID_Trans


IF @vcTN = 'AppDependentCoverage50'
	BEGIN
		UPDATE	AppDependentCoverage50
		SET		CampusDependentCoveragesID = @iCampusID,
				ChangeFlag = 'I'
		WHERE	mapJobsID = @iJobID
		AND		DependentCoveragesID = @iMapperID


		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 16

				GOTO ERRORHANDLER
			END
	END
	
	
IF @vcTN = 'Dependents50'
	BEGIN
		UPDATE	Dependents50
		SET		CampusDependentsID = @iCampusID,
				ChangeFlag = 'I'
		WHERE	mapJobsID = @iJobID
		AND		DependentsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 17

				GOTO ERRORHANDLER
			END


		UPDATE	AppDependentCoverage50
		SET		CampusDependentsID = @iCampusID
		WHERE	mapJobsID = @iJobID
		AND		DependentsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 18

				GOTO ERRORHANDLER
			END


		UPDATE	BeneficiaryCoveragePercents50
		SET		CampusDependentsID = @iCampusID
		WHERE	mapJobsID = @iJobID
		AND		DependentsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 19

				GOTO ERRORHANDLER
			END


		UPDATE	DependentsAdditionalInfo50
		SET		CampusDependentsID = @iCampusID
		WHERE	mapJobsID = @iJobID
		AND		DependentsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 20

				GOTO ERRORHANDLER
			END


		UPDATE	DependentCOBCoverage50
		SET		CampusDependentsID = @iCampusID
		WHERE	mapJobsID = @iJobID
		AND		DependentsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 21

				GOTO ERRORHANDLER
			END
	END
	
	
IF @vcTN = 'PendingPersCoverage50'
	BEGIN
		UPDATE	PendingPersCoverage50
		SET		PendingPersRecordID = @iCampusID,
				ChangeFlag = 'I'
		WHERE	mapJobsID = @iJobID
		AND		PersonsCoverageID = @iMapperID


		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 22

				GOTO ERRORHANDLER
			END
	END


IF @vcTN = 'PersonCOBCoverage50'
	BEGIN
		UPDATE	PersonCOBCoverage50
		SET		CampusPersonCOBCoverageID = @iCampusID,
				ChangeFlag = 'I'
		WHERE	mapJobsID = @iJobID
		AND		PersonCOBCoverageID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 23

				GOTO ErrorHandler
			END


		UPDATE	DependentCOBCoverage50
		SET		CampusPersonCOBCoverageID = @iCampusID
		WHERE	mapJobsID = @iJobID
		AND		PersonCOBCoverageID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 24

				GOTO ErrorHandler
			END
	END
	

IF @vcTN = 'AppPersonCoverage50'
	BEGIN
		UPDATE	AppPersonCoverage50
		SET		CampusPersonsCoverageID = CAST(@iCampusID AS varchar),
				ChangeFlag = 'I'
		WHERE	mapJobsID = @iJobID
		AND		PersonsCoverageID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 25

				GOTO ErrorHandler
			END


		UPDATE	PPC
		SET		CampusPersonsCoverageID = CAST(@iCampusID AS varchar),
				AppPersonRecordID = @iAPCID
		FROM	PendingPersCoverage50 AS PPC
				INNER JOIN AppPersonCoverage50 AS APC 	ON 	APC.mapJobsID 			= 	PPC.mapJobsID
														AND	APC.PersonsCoverageID 	= 	PPC.PersonsCoverageID
		WHERE	PPC.mapJobsID = @iJobID
		AND		PPC.PersonsCoverageID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 26

				GOTO ErrorHandler
			END


		UPDATE	AppDependentCoverage50
		SET		CampusPersonsCoverageID = CAST(@iCampusID AS varchar),
				AppPersonRecordID = @iAPCID
		WHERE	mapJobsID = @iJobID
		AND		PersonsCoverageID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 27

				GOTO ErrorHandler
			END


		UPDATE	PersonsLevelCoverage50
		SET		CampusPersonsCoverageID = CAST(@iCampusID AS varchar)
		WHERE	mapJobsID = @iJobID
		AND		PersonsCoverageID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 28

				GOTO ErrorHandler
			END
	END
	

IF @vcTN = 'Persons50'
	BEGIN
		-- Update Persons50 table
		UPDATE	Persons50
		SET		CampusPersonsID = @iCampusID,
				ChangeFlag = 'I'
		WHERE	mapJobsID = @iJobID
		AND		PersonsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 1

				GOTO ErrorHandler
			END


		-- Update AppPersonCoverage50 table
		UPDATE	AppPersonCoverage50
		SET		CampusPersonsID = @iCampusID
		WHERE	mapJobsID = @iJobID
		AND		PersonsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 2

				GOTO ErrorHandler
			END


		-- Update PendingPersCoverage50 table
		UPDATE	PPC
		SET		CampusPersonsID = @iCampusID
		FROM	PendingPersCoverage50 AS PPC
				INNER JOIN AppPersonCoverage50 AS APC 	ON 	APC.mapJobsID			=	PPC.mapJobsID
														AND	APC.PersonsCoverageID 	= 	PPC.PersonsCoverageID
														AND APC.PersonsID 			= 	PPC.PersonsID
		WHERE	PPC.mapJobsID = @iJobID
		AND		PPC.PersonsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 3

				GOTO ErrorHandler
			END


		-- Update Dependents50 table
		UPDATE	Dependents50
		SET		CampusPersonsID = @iCampusID
		WHERE	mapJobsID = @iJobID
		AND		PersonsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 4

				GOTO ErrorHandler
			END


		-- Update PersonCOBCoverage50 table
		UPDATE	PersonCOBCoverage50
		SET		CampusPersonsID = @iCampusID
		WHERE	mapJobsID = @iJobID
		AND		PersonsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 5

				GOTO ErrorHandler
			END


		-- Update PersonInfoValue50 table
		UPDATE	PersonInfoValue50
		SET		CampusPersonsID = @iCampusID
		WHERE	mapJobsID = @iJobID
		AND		PersonsID = @iMapperID

		
		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 6

				GOTO ErrorHandler
			END


		-- Update PersonOrgDateValue50 table
		UPDATE	PersonOrgDateValue50
		SET		CampusPersonsID = @iCampusID
		WHERE	PersonsID = @iMapperID

		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 7

				GOTO ErrorHandler
			END


		-- Update PersonOrgValue50 table
		UPDATE	PersonOrgValue50
		SET		CampusPersonsID = @iCampusID
		WHERE	PersonsID = @iMapperID

		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 8

				GOTO ErrorHandler
			END


		-- Update PersonSalaryIllustration50 table
		UPDATE	PersonSalaryIllustration50
		SET		CampusPersonsID = @iCampusID
		WHERE	PersonsID = @iMapperID

		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 9

				GOTO ErrorHandler
			END


		-- Update PersonSalaryValue50 table
		UPDATE	PersonSalaryValue50
		SET		CampusPersonsID = @iCampusID
		WHERE	PersonsID = @iMapperID

		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 10

				GOTO ErrorHandler
			END


		-- Update BeneficiaryCoveragePercents50 table
		UPDATE	BeneficiaryCoveragePercents50
		SET		CampusPersonsID = @iCampusID
		WHERE	PersonsID = @iMapperID

		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 11

				GOTO ErrorHandler
			END


		-- Update PersonAdditionalInfo50 table
		UPDATE	PersonAdditionalInfo50
		SET		CampusPersonsID = @iCampusID
		WHERE	PersonsID = @iMapperID

		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 12

				GOTO ErrorHandler
			END


		-- Update DependentCOBCoverage50 table
		UPDATE	DependentCOBCoverage50
		SET		CampusPersonsID = @iCampusID
		WHERE	PersonsID = @iMapperID

		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 13

				GOTO ErrorHandler
			END


		-- Update PersonsLevelCoverage50 table
		UPDATE	PersonsLevelCoverage50
		SET		CampusPersonsID = @iCampusID
		WHERE	PersonsID = @iMapperID

		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 14

				GOTO ErrorHandler
			END


		-- Update NextYearSalaries50 table
		UPDATE	NextYearSalaries50
		SET		CampusPersonsID = @iCampusID
		WHERE	PersonsID = @iMapperID

		IF @@ERROR != 0 
			BEGIN
				SET @intErrNo = 15

				GOTO ErrorHandler
			END
	END
	

COMMIT TRANSACTION Update_CampusPersonID_Trans


RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE
			WHEN @intErrNo <= 28 THEN "Cannot update Campus ID for " + @vcTN + " table!"
			ELSE "Unknown error occured."
		END

	ROLLBACK TRANSACTION Update_CampusPersonID_Trans

	RAISERROR(@vcMsg, 16, 1)

	RETURN





GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

