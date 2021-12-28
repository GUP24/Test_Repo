SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS OFF 
GO






CREATE    FUNCTION [dbo].[ParentDMTableID] (@ChildDMTableID int, @DefaultValue int = null)  

RETURNS int

BEGIN 
DECLARE @ParentDMTableID int

SET @ParentDMTableID = CASE 
-- ******* MATCH TO LOOP 2000 INS ***********
	WHEN @ChildDMTableID IN (
		3, 					-- 2000 - REF Subscriber Number [Emp]
		5,					-- 2000 - REF Member Policy Number [Emp]
		7, 310, 311, 312, 313, 314, 315, 316,	-- 2000 - REF Member ID Number [Emp]
		9,					-- 2000 - REF Prior Coverage Months [Emp]
		11, 105, 107, 109, 111, 119, 120, 121, 
		122, 123, 124, 125, 126, 127, 128, 307,
		419, 					-- 2000 - DTP Member Level Dates [Emp]
		13					-- 2100A - NM1 - Member Name [Emp] 
		)
	THEN 1 -- 2000 INS [Emp]

	WHEN @ChildDMTableID IN (
		4, 					-- 2000 - REF Subscriber Number [Dep]
		6,					-- 2000 - REF Member Policy Number [Dep]
		8, 317, 318, 319, 320, 321, 322, 323,	-- 2000 - REF Member ID Number [Dep]
		10,					-- 2000 - REF Prior Coverage Months [Dep]
		12, 110, 112, 129, 130, 131, 132, 133, 
		134, 135, 308, 420,			-- 2000 - DTP Member Level Dates [Dep]
		14					-- 2100A - NM1 - Member Name [Dep] 
		)
	THEN 2 -- 2000 INS [Dep]


-- ******* MATCH TO LOOP 2100A NM1 ***********
	WHEN @ChildDMTableID IN (15, 17, 19, 21, 23, 25, 
					27, 29, 35, 37, 39)		
		THEN 13	  -- 2100A - NM1 - Member Name [Emp]

	WHEN @ChildDMTableID IN (14, 16, 18, 20, 22, 24, 
					26, 28, 30, 36, 38, 40)

		THEN 14	  -- 2100A - NM1 - Member Name [Dep]


-- ******* MATCH TO LOOP 2300 HD ***********
	WHEN @ChildDMTableID IN (75, 77, 79, 81, 113, 115, 117) 	THEN 73   -- HD 1st [Emp]
	WHEN @ChildDMTableID IN (76, 78, 80, 82, 114, 116, 118) 	THEN 74	  -- HD 1st [Dep]
	WHEN @ChildDMTableID IN (334, 344, 354, 364, 374, 384, 394)	THEN 324  -- HD 2nd [Emp]
	WHEN @ChildDMTableID IN (339, 349, 359, 369, 379, 389, 399) 	THEN 329  -- HD 2nd [Dep]
	WHEN @ChildDMTableID IN (335, 345, 355, 365, 375, 385, 395) 	THEN 325  -- HD 3rd [Emp]
	WHEN @ChildDMTableID IN (340, 350, 360, 370, 380, 390, 400) 	THEN 330  -- HD 3rd [Dep]
	WHEN @ChildDMTableID IN (336, 346, 356, 366, 376, 386, 396) 	THEN 326  -- HD 4th [Emp]
	WHEN @ChildDMTableID IN (341, 351, 361, 371, 381, 391, 401) 	THEN 331  -- HD 4th [Dep]
	WHEN @ChildDMTableID IN (337, 347, 357, 367, 377, 387, 397) 	THEN 327  -- HD 5th [Emp]
	WHEN @ChildDMTableID IN (342, 352, 362, 372, 382, 392, 402) 	THEN 332  -- HD 5th [Dep]
	WHEN @ChildDMTableID IN (338, 348, 358, 368, 378, 388, 398) 	THEN 328  -- HD 6th [Emp]
	WHEN @ChildDMTableID IN (343, 353, 363, 373, 383, 393, 403) 	THEN 333  -- HD 6th [Dep]

-- ******* Custom DMTables for PLIC C04... ***********
	WHEN @ChildDMTableID IN (143, 144, 145, 146, 147, 148, 149, 150, 151, 288, 152, 157) 	THEN 142
	WHEN @ChildDMTableID IN (161, 162, 163, 164, 165, 166, 167, 168, 169, 289, 170, 175) 	THEN 160
	WHEN @ChildDMTableID IN (179, 180, 181, 182, 183, 184, 185, 186, 187, 290, 188, 193) 	THEN 178
	WHEN @ChildDMTableID IN (197, 198, 199, 200, 201, 202, 203, 204, 205, 291, 206, 211) 	THEN 196
	WHEN @ChildDMTableID IN (215, 216, 217, 218, 219, 220, 221, 222, 223, 292, 224, 229) 	THEN 214
	WHEN @ChildDMTableID IN (233, 234, 235, 236, 237, 238, 239, 240, 241, 293, 242, 247) 	THEN 232
	WHEN @ChildDMTableID IN (153, 154, 155, 156) 						THEN 152
	WHEN @ChildDMTableID IN (171, 172, 173, 174) 						THEN 170
	WHEN @ChildDMTableID IN (189, 190, 191, 192) 						THEN 188
	WHEN @ChildDMTableID IN (207, 208, 209, 210) 						THEN 206
	WHEN @ChildDMTableID IN (225, 226, 227, 228) 						THEN 224
	WHEN @ChildDMTableID IN (243, 244, 245, 246) 						THEN 242
	WHEN @ChildDMTableID IN (158, 159)				 			THEN 157
	WHEN @ChildDMTableID IN (176, 177)		 					THEN 175
	WHEN @ChildDMTableID IN (194, 195)				 			THEN 193
	WHEN @ChildDMTableID IN (212, 213)				 			THEN 211
	WHEN @ChildDMTableID IN (230, 231)				 			THEN 229
	WHEN @ChildDMTableID IN (248, 249)				 			THEN 247
	WHEN @ChildDMTableID IN (295, 296, 297, 298, 303) 					THEN 294
	WHEN @ChildDMTableID IN (299, 300, 301, 302) 						THEN 298
	WHEN @ChildDMTableID IN (304) 								THEN 303
	WHEN @ChildDMTableID IN (253,254)			 				THEN 252
	WHEN @ChildDMTableID IN (256,257)			 				THEN 255
	WHEN @ChildDMTableID IN (259,260)			 				THEN 258
	WHEN @ChildDMTableID IN (262,263)			 				THEN 261
	WHEN @ChildDMTableID IN (265,266)			 				THEN 264
	WHEN @ChildDMTableID IN (268,269)			 				THEN 267
	WHEN @ChildDMTableID IN (271,272)			 				THEN 270
	WHEN @ChildDMTableID IN (274,275)			 				THEN 273
	WHEN @ChildDMTableID IN (277,278)			 				THEN 276
	WHEN @ChildDMTableID IN (280,281)			 				THEN 279
	WHEN @ChildDMTableID IN (283,284)			 				THEN 282
	WHEN @ChildDMTableID IN (286,287)			 				THEN 285



	
END

SET @ParentDMTableID = IsNull(@ParentDMTableID, @DefaultValue)

RETURN @ParentDMTableID

END








GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

