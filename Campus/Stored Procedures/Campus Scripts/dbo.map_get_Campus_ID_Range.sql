SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_max_AppPersonCovg_ids    Script Date: 02/28/2006 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_get_Campus_ID_Range]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_get_Campus_ID_Range]
GO

CREATE procedure [dbo].[map_get_Campus_ID_Range]
	@iEmpID 		int,
	@vcTN			varchar(255),
	@iRange			int,
	@iMapperID		int,
	@iAppID			int		OUTPUT,
	@iCampusID		int		OUTPUT,
	@iSaveOrder		int		OUTPUT
	
			     
/******************************************************************
Purpose :   This will retrieve 
				1) the Max(AppPersonRecordID) 	+ 1 From AppPersonCoverage
				2) the Max(PersonCoverageID) 	+ 1 From AppPersonCoverage
				3) the Max(PersonCoverageID) 	+ 1 From PersonCoverage
				4) the Max(PersonCoverageID) 	+ 1 From PendingPersonCoverage
				5) the Max(SaveOrder) 			+ 1 From AppPersonCoverage Where PersonCoverageID = x
			for the AppPersonCoverage table to use in Mapper

Inputs :   	iEmployersID	@iEmpID 
			JobID		@iJobID 
		
Returns :   SaveOrder

Authors :	Hung Bui		Created		09/21/2001

			Thuy Bui		06/20/2005	6.6
			
			Thuy Bui		02/23/2006	modified to use w/ BASyncData.DLL .NET version

FieldID	FieldName					Table
	1	PersonsID					Persons
	2	PersonsCoverageID			Max of PersonCoverage, AppPersonCoverage and PendingPersCoverage
	3	AppPersonRecordID			AppPersonCoverage
	4	PendingPersRecordID			PendingPersCoverage
	5	PersonsCoverageID			Max of NextYearPersonCoverage and NextYearPendingPersCoverage
	6	DependentsID				Dependents
	7	DependentCoveragesID		Max of DependentCoverage and AppDependentCoverage
	8	AppDepRecordID				AppDependentCoverage
	9	DependentCoveragesID		NextYearDependentCoverage
	10	PersonCOBCoverageID			PersonCOBCoverage
	11	TableRecordID				PersonDependentCOBRACoverage
	12	RejectedID					RejectedAppDependentCoverage
	13	RejectedAppID				RejectedAppPersonCoverage
	14	RejectedID					RejectedNYPendingPersCoverage
	15	RejectedID					RejectedPendingPersCoverage
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

DECLARE @iErrNo		 	int
DECLARE @vcMsg			varchar(255)

/*
DECLARE @iEmpID 		int,
		@vcTN			varchar(255),
		@iRange			int,
		@iMapperID		int,
		@iAppID			int,
		@iCampusID		int,
		@iSaveOrder		int
		
SELECT	@iEmpID 		=	xxx,
		@vcTN			=	'',
		@iRange			=	xxx,
		@iMapperID		=	xxx,
		@iAppID			=	0,
		@iCampusID		=	0,
		@iSaveOrder		=	0
		
*/

DECLARE	@iEmployersID 		int,
		@iAuditLogonID 		int,
		@iStartID 			int,
		@iEndID 			int

SELECT	@iEmployersID 		= 0,
		@iAuditLogonID 		= -99,
		@iStartID 			= 0,
		@iEndID 			= 0


SELECT	@iEmployersID = [EmployersID]
FROM	Employers
WHERE	[EmployerKey] = CAST(@iEmpID AS varchar)

SET @iEmployersID = ISNULL(@iEmployersID, 0)

IF @iEmployersID = 0
	RAISERROR ('iEmployersID cannot be zero! Please contact support staff', 16, 1)


IF @vcTN = 'AppDependentCoverage'
	BEGIN
		EXEC dbo.stp_S_NewID	@FieldID 			= 	8,
								@Range 				= 	@iRange,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	@iEmployersID,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	@iMapperID,
								@AuditLogonID 		= 	@iAuditLogonID,
								@StartID 			= 	@iStartID		OUTPUT,
								@EndID 				= 	@iEndID			OUTPUT

		SET @iAppID = @iEndID


		EXEC dbo.stp_S_NewID	@FieldID 			= 	7,
								@Range 				= 	@iRange,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	@iEmployersID,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	@iMapperID,
								@AuditLogonID 		= 	@iAuditLogonID,
								@StartID 			= 	@iStartID		OUTPUT,
								@EndID 				= 	@iEndID			OUTPUT

		SET @iCampusID = @iEndID


		-- Max(SaveOrder) + 1 From AppPersonCoverage Where PersonCoverageID = x
		SELECT  @iSaveOrder = ISNULL(Max(SaveOrder), 0) + 1
		FROM 	AppPersonCoverage
		WHERE 	PersonsCoverageID = @iMapperID


		IF @@ERROR != 0 
			BEGIN
				SET		@iErrNo = 1
				GOTO 	ERRHANDLER
			END
	END
ELSE 
	IF @vcTN = 'AppPersonCoverage'
		BEGIN
			EXEC dbo.stp_S_NewID	@FieldID 			= 	3,
									@Range 				= 	@iRange,
									@PersonsID 			= 	0,
									@ProductsID 		= 	0,
									@EmployersID 		= 	@iEmployersID,
									@DependentsID 		= 	0,
									@PersonsCoverageID 	= 	@iMapperID,
									@AuditLogonID 		= 	@iAuditLogonID,
									@StartID 			= 	@iStartID		OUTPUT,
									@EndID 				= 	@iEndID			OUTPUT

			SET @iAppID = @iEndID


			EXEC dbo.stp_S_NewID	@FieldID 			= 	2,
									@Range 				= 	@iRange,
									@PersonsID 			= 	0,
									@ProductsID 		= 	0,
									@EmployersID 		= 	@iEmployersID,
									@DependentsID 		= 	0,
									@PersonsCoverageID 	= 	@iMapperID,
									@AuditLogonID 		= 	@iAuditLogonID,
									@StartID 			= 	@iStartID		OUTPUT,
									@EndID 				= 	@iEndID			OUTPUT

			SET @iCampusID = @iEndID


			-- Max(SaveOrder) + 1 From AppPersonCoverage Where PersonCoverageID = x
			SELECT  @iSaveOrder = ISNULL(Max(SaveOrder), 0) + 1
			FROM 	AppPersonCoverage
			WHERE 	PersonsCoverageID = @iMapperID


			IF @@ERROR != 0 
				BEGIN
					SET		@iErrNo = 1
					GOTO 	ERRHANDLER
				END
		END
	ELSE
		BEGIN
			DECLARE	@iFieldID			int,
					@tiPrintOnly		tinyint

			SELECT	@iFieldID			= 0,
					@tiPrintOnly		= 0


			SELECT	@iFieldID =
						CASE
							WHEN @vcTN = 'Persons' 							THEN 1
							WHEN @vcTN = 'PersonCoverage' 					THEN 2
							WHEN @vcTN = 'AppPersonCoverage' 				THEN 3
							WHEN @vcTN = 'PendingPersCoverage' 				THEN 4
							WHEN @vcTN = 'NextYearPersonCoverage' 			THEN 5
							WHEN @vcTN = 'Dependents' 						THEN 6
							WHEN @vcTN = 'DependentCoverage' 				THEN 7
							WHEN @vcTN = 'AppDependentCoverage' 			THEN 8
							WHEN @vcTN = 'NextYearDependentCoverage' 		THEN 9
							WHEN @vcTN = 'PersonCOBCoverage' 				THEN 10
							WHEN @vcTN = 'PersonDependentCOBRACoverage' 	THEN 11
							WHEN @vcTN = 'RejectedAppDependentCoverage' 	THEN 12
							WHEN @vcTN = 'RejectedAppPersonCoverage' 		THEN 13
							WHEN @vcTN = 'RejectedNYPendingPersCoverage' 	THEN 14
							WHEN @vcTN = 'RejectedPendingPersCoverage' 		THEN 15
							ELSE 0
						END

			EXEC dbo.stp_S_NewID	@FieldID 			= 	@iFieldID,
									@Range 				= 	@iRange,
									@PersonsID 			= 	0,
									@ProductsID 		= 	0,
									@EmployersID 		= 	@iEmployersID,
									@DependentsID 		= 	0,
									@PersonsCoverageID 	= 	@iMapperID,
									@AuditLogonID 		= 	@iAuditLogonID,
									@StartID 			= 	@iStartID		OUTPUT,
									@EndID 				= 	@iEndID			OUTPUT


			SELECT	@iCampusID = @iEndID


			IF @@ERROR != 0 
				BEGIN
					SET		@iErrNo = 1
					GOTO 	ERRHANDLER
				END
		END
	
	
RETURN


ERRHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'Cannot get max ids for ' + @vcTN + ' table!'
			
			ELSE 'Unknown error occured.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN
	
	
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

